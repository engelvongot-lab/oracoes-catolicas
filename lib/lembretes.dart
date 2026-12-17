import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Um lembrete diário de oração.
class Lembrete {
  Lembrete({
    required this.id,
    required this.titulo,
    required this.texto,
    required this.categoria,
    required this.hora,
    required this.minuto,
    this.ativo = false,
  });

  final int id;
  final String titulo;
  final String texto;

  /// Categoria aberta ao tocar na notificação.
  final String categoria;
  int hora;
  int minuto;
  bool ativo;

  String get horario =>
      '${hora.toString().padLeft(2, '0')}:${minuto.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {'id': id, 'hora': hora, 'minuto': minuto, 'ativo': ativo};
}

List<Lembrete> lembretesPadrao() => [
      Lembrete(id: 1, titulo: 'Oração da manhã', texto: 'Comece o dia com Deus.',
          categoria: 'ao-acordar', hora: 6, minuto: 30),
      Lembrete(id: 2, titulo: 'Angelus', texto: 'O Anjo do Senhor anunciou a Maria...',
          categoria: 'durante-dia', hora: 12, minuto: 0),
      Lembrete(id: 3, titulo: 'Hora da Misericórdia', texto: 'Jesus, eu confio em vós!',
          categoria: 'terco-devocoes', hora: 15, minuto: 0),
      Lembrete(id: 4, titulo: 'Terço', texto: 'Que tal rezar o Terço hoje?',
          categoria: 'terco-devocoes', hora: 18, minuto: 0),
      Lembrete(id: 5, titulo: 'Oração da noite', texto: 'Exame de consciência e entrega da noite.',
          categoria: 'antes-dormir', hora: 22, minuto: 0),
    ];

/// Agenda as notificações diárias usando o sistema (Android e Windows).
/// Navegadores não permitem notificações agendadas, então na versão web os
/// lembretes ficam desativados.
class ServicoLembretes {
  ServicoLembretes(this._prefs) {
    final salvos = _prefs.getString('lembretes');
    if (salvos != null) {
      for (final j in (jsonDecode(salvos) as List<dynamic>).cast<Map<String, dynamic>>()) {
        for (final l in lembretes) {
          if (l.id == j['id']) {
            l
              ..hora = j['hora'] as int
              ..minuto = j['minuto'] as int
              ..ativo = j['ativo'] as bool;
          }
        }
      }
    }
  }

  final SharedPreferences _prefs;
  final List<Lembrete> lembretes = lembretesPadrao();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _iniciado = false;

  /// Chamado quando o usuário toca numa notificação (recebe a categoria).
  void Function(String categoria)? aoTocar;

  static bool get disponivel =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.windows);

  static bool get ehWindows => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// Inicia o plugin e devolve a categoria da notificação que abriu o app, se houver.
  Future<String?> iniciar() async {
    if (!disponivel || _iniciado) return null;
    try {
      tzdata.initializeTimeZones();
      try {
        final local = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(local.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notificacao'),
          windows: WindowsInitializationSettings(
            appName: 'Orações Católicas',
            appUserModelId: 'OracoesCatolicas.App',
            guid: '4eaf1eeb-c0c6-4952-9950-4098d495998a',
            groupName: 'lembretes',
          ),
        ),
        onDidReceiveNotificationResponse: (r) {
          final c = r.payload;
          if (c != null && c.isNotEmpty) aoTocar?.call(c);
        },
      );
      _iniciado = true;
      final abertura = await _plugin.getNotificationAppLaunchDetails();
      // No Windows os lembretes são agendados dia a dia; renova a cada abertura.
      if (ehWindows) await reagendar();
      if (abertura?.didNotificationLaunchApp ?? false) {
        return abertura!.notificationResponse?.payload;
      }
    } catch (e) {
      debugPrint('Lembretes indisponíveis: $e');
    }
    return null;
  }

  Future<void> salvarEAgendar() async {
    await _prefs.setString(
        'lembretes', jsonEncode(lembretes.map((l) => l.toJson()).toList()));
    await reagendar();
  }

  /// Pede permissão para mostrar notificações (Android 13 ou mais novo).
  Future<void> pedirPermissao() async {
    if (!_iniciado) return;
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> reagendar() async {
    if (!_iniciado) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {}
    const detalhes = NotificationDetails(
      android: AndroidNotificationDetails(
        'lembretes',
        'Lembretes de oração',
        channelDescription: 'Lembretes diários nos horários escolhidos',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    final agora = tz.TZDateTime.now(tz.local);
    for (final l in lembretes.where((l) => l.ativo)) {
      var proximo = tz.TZDateTime(tz.local, agora.year, agora.month, agora.day, l.hora, l.minuto);
      if (!proximo.isAfter(agora)) proximo = proximo.add(const Duration(days: 1));
      try {
        if (ehWindows) {
          // O Windows não repete notificações: agenda os próximos 14 dias.
          for (var d = 0; d < 14; d++) {
            await _plugin.zonedSchedule(
              id: l.id * 100 + d,
              title: l.titulo,
              body: l.texto,
              scheduledDate: proximo.add(Duration(days: d)),
              notificationDetails: detalhes,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              payload: l.categoria,
            );
          }
        } else {
          await _plugin.zonedSchedule(
            id: l.id,
            title: l.titulo,
            body: l.texto,
            scheduledDate: proximo,
            notificationDetails: detalhes,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: l.categoria,
          );
        }
      } catch (e) {
        debugPrint('Não foi possível agendar ${l.titulo}: $e');
      }
    }
  }
}
