import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:usahakonten/app.dart';
import 'package:usahakonten/core/router.dart';
import 'package:usahakonten/core/routes.dart';
import 'package:usahakonten/data/database/app_database.dart';
import 'package:usahakonten/data/repositories/invoice_repository.dart';
import 'package:usahakonten/data/repositories/transaksi_repository.dart';
import 'package:usahakonten/features/auth/auth_controller.dart';
import 'package:usahakonten/features/collection/share_intent_listener.dart';
import 'package:usahakonten/providers/app_providers.dart';

class _UnlockedAuth extends AuthController {
  @override
  AuthStatus build() => AuthStatus.unlocked;
}

/// Regresi bug v1.5.0: Verifikasi invoice → buka transaksi = layar kosong
/// (kerangka tab tergandakan saat rute tab didorong dari rute di luar kerangka).
/// Tiap skenario memakai aplikasi baru agar kegagalan tidak saling memengaruhi.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() => initializeDateFormatting('id_ID'));

  // [mulai (go), lewat (push, opsional), tujuan (push), teks yang harus tampil di tujuan]
  final scenarios = <String, List<String?>>{
    'Usaha → Verifikasi invoice → transaksi': ['/usaha', Routes.verifikasiInvoice, 'TRX', 'Catat bayar'],
    'Beranda → Laporan → transaksi': ['/beranda', Routes.laporan, 'TRX', 'Catat bayar'],
    'Beranda → Laporan → ide konten': ['/beranda', Routes.laporan, 'IDEA', 'Ide uji'],
    'Pengaturan → Tanda tangan → Verifikasi invoice': [Routes.pengaturan, Routes.tandaTangan, Routes.verifikasiInvoice, 'Pindai QR invoice'],
    'Pengaturan → koleksi/baru (share link)': ['/beranda', Routes.pengaturan, '/koleksi/baru', 'Tambah ke Koleksi'],
    'Backup → koleksi/baru (share link)': [Routes.pengaturan, Routes.backup, '/koleksi/baru', 'Tambah ke Koleksi'],
    'Beranda → transaksi (tab lain)': ['/beranda', null, 'TRX', 'Catat bayar'],
    'Catatan → ide konten (tab lain)': ['/catatan', null, 'IDEA', 'Ide uji'],
    'Usaha → Pengaturan (tab lain) → Ubah PIN': ['/usaha', Routes.pengaturan, Routes.ubahPin, 'PIN lama'],
  };

  for (final sc in scenarios.entries) {
    testWidgets(sc.key, (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final db = AppDatabase(NativeDatabase.memory());
      late String trxId, ideaId;
      await tester.runAsync(() async {
        trxId = (await TransaksiRepository(db, InvoiceRepository(db)).createTransaction(
                const TrxInput(type: 'sale', items: [TrxItemInput(name: 'Desain logo', qty: 1, price: 500000)])))
            .id;
        ideaId = (await db.into(db.contentIdeas).insertReturning(ContentIdeasCompanion.insert(title: 'Ide uji'))).id;
      });
      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        authControllerProvider.overrideWith(_UnlockedAuth.new),
        shareIntentEnabledProvider.overrideWithValue(false),
      ]);
      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const UsahaKontenApp()));
      final router = container.read(routerProvider);
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      final [start, via, target, expectText] = sc.value;
      router.go(start!);
      await settle();
      if (via != null) {
        router.push(via);
        await settle();
      }
      final to = switch (target) {
        'TRX' => '/usaha/transaksi/$trxId',
        'IDEA' => '/konten/ide/$ideaId',
        _ => target!,
      };
      router.push(to);
      await settle();
      expect(tester.takeException(), isNull, reason: 'navigasi ke $to');
      expect(find.textContaining(expectText!), findsWidgets, reason: 'layar tujuan harus tampil (bukan kosong)');

      // Tombol kembali kembali ke layar sebelumnya.
      if (via != null) {
        router.pop();
        await settle();
        expect(tester.takeException(), isNull, reason: 'kembali dari $to');
      }

      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => db.close().timeout(const Duration(seconds: 5), onTimeout: () {}));
    });
  }
}
