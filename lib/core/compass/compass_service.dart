import 'dart:async';
import 'dart:math' as math;
import 'package:sensors_plus/sensors_plus.dart';

/// Tilt-compensated compass from the accelerometer and magnetometer.
///
/// Works whether the phone is held flat (points with its top edge) or upright
/// (points with the back camera, the natural way to "point at a building").
/// Same maths as Android's SensorManager.getRotationMatrix.
class CompassService {
  /// Emits the heading in degrees (0 = north, 90 = east), or never if the
  /// device has no magnetometer.
  Stream<double> headings() {
    final controller = StreamController<double>();
    List<double>? a, m;
    double? smooth;
    StreamSubscription<AccelerometerEvent>? sa;
    StreamSubscription<MagnetometerEvent>? sm;

    void update() {
      if (a == null || m == null) return;
      final h = headingFrom(a!, m!);
      if (h == null) return;
      // Low-pass filter on the circle so the needle doesn't jitter.
      if (smooth == null) {
        smooth = h;
      } else {
        final diff = ((h - smooth! + 540) % 360) - 180;
        smooth = (smooth! + diff * .2 + 360) % 360;
      }
      controller.add(smooth!);
    }

    controller.onListen = () {
      sa = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
          .listen((e) {
            a = [e.x, e.y, e.z];
            update();
          }, onError: (_) {});
      sm = magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval)
          .listen((e) {
            m = [e.x, e.y, e.z];
            update();
          }, onError: (_) {});
    };
    controller.onCancel = () async {
      await sa?.cancel();
      await sm?.cancel();
    };
    return controller.stream;
  }

  /// One heading from raw gravity [g] and geomagnetic [e] vectors (device axes).
  static double? headingFrom(List<double> g, List<double> e) {
    final ax = g[0], ay = g[1], az = g[2];
    final ex = e[0], ey = e[1], ez = e[2];
    // H = E × A points east; M = A × H points north (both in device axes).
    var hx = ey * az - ez * ay, hy = ez * ax - ex * az, hz = ex * ay - ey * ax;
    final normH = math.sqrt(hx * hx + hy * hy + hz * hz);
    final normA = math.sqrt(ax * ax + ay * ay + az * az);
    if (normH < .1 || normA < .1) return null; // free fall or no field
    hx /= normH;
    hy /= normH;
    hz /= normH;
    final nx = ax / normA, ny = ay / normA, nz = az / normA;
    final my = nz * hx - nx * hz, mz = nx * hy - ny * hx;
    // Flat: point with the top edge (+y). Upright: with the back camera (-z).
    final flat = nz.abs() > .7;
    final east = flat ? hy : -hz, north = flat ? my : -mz;
    return (math.atan2(east, north) * 180 / math.pi + 360) % 360;
  }
}
