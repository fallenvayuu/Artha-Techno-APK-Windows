import 'package:cv_artha_techno_stok/core/constants/app_constants.dart';
import 'package:cv_artha_techno_stok/core/database/app_database.dart';
import 'package:cv_artha_techno_stok/core/utils/service_alarm_helper.dart';
import 'package:cv_artha_techno_stok/features/services/providers/windows_alarm_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

ServiceOrder _makeOrder({
  required int id,
  required String uuid,
  required String code,
  required ServiceStatus status,
  required DateTime receivedAt,
  DateTime? checkAlarmAt,
  DateTime? workStartedAt,
  DateTime? workDeadlineAt,
  DateTime? completedAt,
  DateTime? pickupDeadlineAt,
}) {
  return ServiceOrder(
    id: id,
    syncUuid: uuid,
    serviceCode: code,
    customerName: 'Pelanggan $id',
    customerPhone: '0812345678$id',
    deviceType: 'Laptop',
    brandModel: 'Asus $id',
    serialNumber: '',
    accessories: '',
    physicalCondition: '',
    complaint: 'Mati total',
    diagnosis: '',
    repairAction: '',
    status: status.code,
    cancelReason: '',
    cancelNote: '',
    estimatedCost: 150000,
    finalCost: 0,
    internalCost: 0,
    paymentMethod: '',
    technicianName: '',
    receivedByName: 'Admin',
    pickedUpBy: '',
    notes: '',
    receivedAt: receivedAt,
    checkStartedAt: receivedAt,
    checkAlarmAt: checkAlarmAt,
    checkFollowupAt: checkAlarmAt?.add(const Duration(days: 1)),
    workStartedAt: workStartedAt,
    workDeadlineAt: workDeadlineAt,
    completedAt: completedAt,
    pickupDeadlineAt: pickupDeadlineAt,
    pickedUpAt: null,
    cancelledAt: null,
    createdAt: receivedAt,
    updatedAt: receivedAt,
  );
}

void main() {
  final now = DateTime(2026, 12, 26, 10, 0);

  group('evaluateWindowsAlarmAlerts', () {
    test('menggabungkan alarm cek, pengerjaan 7 hari, dan pengambilan 1 bulan',
        () {
      final orders = [
        // Cek terlambat 1 hari
        _makeOrder(
          id: 1,
          uuid: 'u-check',
          code: 'SRV-001',
          status: ServiceStatus.prosesCek,
          receivedAt: now.subtract(const Duration(days: 3)),
          checkAlarmAt: now.subtract(const Duration(days: 1)),
        ),
        // Pengerjaan terlambat 3 hari (paling mendesak)
        _makeOrder(
          id: 2,
          uuid: 'u-work',
          code: 'SRV-002',
          status: ServiceStatus.pengerjaan,
          receivedAt: now.subtract(const Duration(days: 10)),
          workStartedAt: now.subtract(const Duration(days: 10)),
          workDeadlineAt: now.subtract(const Duration(days: 3)),
        ),
        // Pengambilan mendekati batas (6 jam lagi)
        _makeOrder(
          id: 3,
          uuid: 'u-pickup',
          code: 'SRV-003',
          status: ServiceStatus.selesai,
          receivedAt: now.subtract(const Duration(days: 35)),
          completedAt: now.subtract(const Duration(days: 30)),
          pickupDeadlineAt: now.add(const Duration(hours: 6)),
        ),
        // Masih aman (5 hari lagi) -> tidak muncul
        _makeOrder(
          id: 4,
          uuid: 'u-safe',
          code: 'SRV-004',
          status: ServiceStatus.pengerjaan,
          receivedAt: now.subtract(const Duration(days: 2)),
          workStartedAt: now.subtract(const Duration(days: 2)),
          workDeadlineAt: now.add(const Duration(days: 5)),
        ),
      ];

      final alerts = evaluateWindowsAlarmAlerts(
        orders: orders,
        now: now,
        snoozedUntilByKey: const {},
        includeDueSoon: true,
      );

      expect(alerts.map((a) => a.order.serviceCode).toList(), [
        'SRV-002', // paling terlambat (-3 hari)
        'SRV-001', // terlambat (-1 hari)
        'SRV-003', // mendekati batas (+6 jam)
      ]);
      expect(alerts[0].kind, ServiceAlarmKind.work);
      expect(alerts[1].kind, ServiceAlarmKind.check);
      expect(alerts[2].kind, ServiceAlarmKind.pickup);
    });

    test('menghentikan alarm otomatis saat Sudah Diambil atau Cancel', () {
      final orders = [
        _makeOrder(
          id: 10,
          uuid: 'u-picked',
          code: 'SRV-010',
          status: ServiceStatus.sudahDiambil,
          receivedAt: now.subtract(const Duration(days: 40)),
          completedAt: now.subtract(const Duration(days: 35)),
          pickupDeadlineAt: now.subtract(const Duration(days: 5)),
        ),
        _makeOrder(
          id: 11,
          uuid: 'u-cancel',
          code: 'SRV-011',
          status: ServiceStatus.dibatalkan,
          receivedAt: now.subtract(const Duration(days: 20)),
          checkAlarmAt: now.subtract(const Duration(days: 18)),
        ),
      ];

      final alerts = evaluateWindowsAlarmAlerts(
        orders: orders,
        now: now,
        snoozedUntilByKey: const {},
        includeDueSoon: true,
      );

      expect(alerts, isEmpty);
    });

    test('snooze 1 jam menahan alarm lalu muncul kembali setelah lewat', () {
      final order = _makeOrder(
        id: 20,
        uuid: 'u-snooze',
        code: 'SRV-020',
        status: ServiceStatus.pengerjaan,
        receivedAt: now.subtract(const Duration(days: 9)),
        workStartedAt: now.subtract(const Duration(days: 9)),
        workDeadlineAt: now.subtract(const Duration(days: 2)),
      );
      final alarm = ServiceAlarmHelper.activeAlarmFor(order, now: now)!;
      final snoozeMap = {
        windowsAlarmKey(alarm): now.add(const Duration(hours: 1)),
      };

      expect(
        evaluateWindowsAlarmAlerts(
          orders: [order],
          now: now.add(const Duration(minutes: 59)),
          snoozedUntilByKey: snoozeMap,
          includeDueSoon: true,
        ),
        isEmpty,
      );

      expect(
        evaluateWindowsAlarmAlerts(
          orders: [order],
          now: now.add(const Duration(hours: 1, seconds: 1)),
          snoozedUntilByKey: snoozeMap,
          includeDueSoon: true,
        ),
        hasLength(1),
      );
    });

    test('includeDueSoon=false hanya memicu alarm yang sudah lewat batas', () {
      final dueSoon = _makeOrder(
        id: 30,
        uuid: 'u-soon',
        code: 'SRV-030',
        status: ServiceStatus.selesai,
        receivedAt: now.subtract(const Duration(days: 30)),
        completedAt: now.subtract(const Duration(days: 29)),
        pickupDeadlineAt: now.add(const Duration(hours: 12)),
      );
      final overdue = _makeOrder(
        id: 31,
        uuid: 'u-over',
        code: 'SRV-031',
        status: ServiceStatus.prosesCek,
        receivedAt: now.subtract(const Duration(days: 3)),
        checkAlarmAt: now.subtract(const Duration(hours: 2)),
      );

      final alerts = evaluateWindowsAlarmAlerts(
        orders: [dueSoon, overdue],
        now: now,
        snoozedUntilByKey: const {},
        includeDueSoon: false,
      );

      expect(alerts.map((a) => a.order.serviceCode).toList(), ['SRV-031']);
    });
  });
}
