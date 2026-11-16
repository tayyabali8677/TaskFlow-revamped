// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'TaskFlow';

  @override
  String get destToday => 'Hoy';

  @override
  String get destInbox => 'Bandeja de entrada';

  @override
  String get destTasks => 'Tareas';

  @override
  String get destCalendar => 'Calendario';

  @override
  String get destProjects => 'Proyectos';

  @override
  String get destHabits => 'Hábitos';

  @override
  String get destFocus => 'Enfoque';

  @override
  String get destNotes => 'Notas';

  @override
  String get destFinance => 'Finanzas';

  @override
  String get destAnalytics => 'Análisis';

  @override
  String get destAutomations => 'Automatizaciones';

  @override
  String get destSettings => 'Ajustes';

  @override
  String get navMore => 'Más';

  @override
  String get navPrimaryLabel => 'Navegación principal';

  @override
  String get navCollapseSidebar => 'Contraer barra lateral';

  @override
  String get navExpandSidebar => 'Expandir barra lateral';

  @override
  String navInboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas en la bandeja de entrada',
      one: '$count tarea en la bandeja de entrada',
    );
    return '$_temp0';
  }

  @override
  String get navMoreSheetTitle => 'Más secciones';

  @override
  String get shellSearchHint => 'Busca tareas, notas, proyectos';

  @override
  String get shellSearchClear => 'Borrar búsqueda';

  @override
  String get shellNewAction => 'Nuevo';

  @override
  String get shellCaptureTitle => 'Agregar rápido';

  @override
  String get shellCaptureBody =>
      'La captura rápida llegará en una fase posterior.';

  @override
  String get shellCaptureClose => 'Cerrar';

  @override
  String get todayTitle => 'Hoy';

  @override
  String todayDate(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get todayOverdue => 'Atrasadas';

  @override
  String get todayDueToday => 'Vencen hoy';

  @override
  String todayTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '$count tarea',
    );
    return '$_temp0';
  }

  @override
  String todayDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Vence el $dateString';
  }

  @override
  String get todayEmptyNewTitle => 'Tu día empieza aquí';

  @override
  String get todayEmptyNew =>
      'Hoy muestra lo que vence ahora y lo que va atrasado. Agrega una tarea arriba y aparecerá aquí.';

  @override
  String get todayEmptyNothingDueTitle => 'No vence nada hoy';

  @override
  String get todayEmptyNothingDue =>
      'Ninguna tarea vence hoy y ninguna está atrasada. Las tareas con fecha de vencimiento aparecen aquí ese día.';

  @override
  String get todayAllDoneTitle => 'Todo listo por hoy';

  @override
  String get todayAllDone => 'Todo lo que vencía está terminado.';

  @override
  String get todayLoadErrorTitle => 'No se pudo cargar Hoy';

  @override
  String get todayLoadError =>
      'Tus tareas están a salvo. Inténtalo de nuevo y, si sigue pasando, reinicia TaskFlow.';

  @override
  String get todayRetry => 'Intentar de nuevo';

  @override
  String get todayQuickAddLabel => 'Agregar una tarea para hoy';

  @override
  String get todayQuickAddHint => 'Agregar una tarea para hoy';

  @override
  String get todayQuickAddButton => 'Agregar';

  @override
  String get todayQuickAddFailed => 'No se pudo agregar la tarea.';

  @override
  String get todayCompleteFailed => 'No se pudo actualizar la tarea.';

  @override
  String priorityLabel(String level) {
    return 'Prioridad: $level';
  }

  @override
  String get priorityVeryHigh => 'Muy alta';

  @override
  String get priorityHigh => 'Alta';

  @override
  String get priorityMedium => 'Media';

  @override
  String get priorityLow => 'Baja';

  @override
  String get priorityVeryLow => 'Muy baja';

  @override
  String get placeholderComingSoon =>
      'Esta sección llegará en una fase posterior.';

  @override
  String get settingsAboutTitle => 'Acerca de';

  @override
  String settingsVersionRow(String version) {
    return 'Versión $version';
  }

  @override
  String get spikeNotifTitle => 'Prueba de notificaciones';

  @override
  String get spikeNotifIntro =>
      'Prueba para desarrolladores de recordatorios que suenan con TaskFlow cerrado. Programa uno y cierra la app por completo.';

  @override
  String get spikeRequestPermission => 'Solicitar permiso';

  @override
  String get spikeFireIn10s => 'Recuérdame en 10 segundos';

  @override
  String get spikeFireIn2m => 'Recuérdame en 2 minutos';

  @override
  String get spikeCancelAll => 'Cancelar recordatorios programados';

  @override
  String get spikeActionOpen => 'Abrir';

  @override
  String get spikeActionDone => 'Hecho';

  @override
  String get spikeReminderTitle => 'Recordatorio de prueba de TaskFlow';

  @override
  String get spikeReminderBody =>
      'Si puedes leer esto con la app cerrada, la programación funciona.';

  @override
  String spikePermissionResult(String result) {
    return 'Permiso: $result';
  }

  @override
  String spikeScheduled(String time, int count) {
    return 'Programado para $time. Pendientes: $count.';
  }

  @override
  String spikeCancelled(int count) {
    return 'Cancelado. Pendientes: $count.';
  }

  @override
  String spikeActivated(String location, String action) {
    return 'Abierto desde un recordatorio: $location, acción: $action';
  }

  @override
  String get spikeActionNone => 'ninguna';

  @override
  String spikeError(String message) {
    return 'Error: $message';
  }

  @override
  String get bootstrapErrorTitle => 'TaskFlow no pudo iniciar';

  @override
  String get bootstrapErrorBody =>
      'No se pudo abrir la base de datos. No se cambió nada. Inténtalo de nuevo; si sigue pasando, reinicia tu dispositivo.';

  @override
  String get routeNotFoundTitle => 'Página no encontrada';

  @override
  String get routeUnavailableTitle => 'Esto ya no está disponible';

  @override
  String get routeUnavailableBody =>
      'Puede que se haya eliminado o que el enlace esté desactualizado.';

  @override
  String get routeUnavailableGoToTasks => 'Ir a Tareas';

  @override
  String get routeUnavailableGoToProjects => 'Ir a Proyectos';

  @override
  String routeNotFoundBody(String location) {
    return 'No hay ninguna página en $location.';
  }

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonUnsavedTitle => '¿Descartar tus cambios?';

  @override
  String get commonUnsavedMessage =>
      'Tienes cambios sin guardar. Si sales ahora, se perderán.';

  @override
  String get commonUnsavedDiscard => 'Descartar';

  @override
  String get commonUnsavedKeepEditing => 'Seguir editando';

  @override
  String get commonUnsavedSave => 'Guardar';

  @override
  String get commonLoading => 'Cargando';

  @override
  String get commonDismiss => 'Descartar';

  @override
  String get commonBackToTasks => 'Volver a Tareas';

  @override
  String get commonBackToProjects => 'Volver a Proyectos';

  @override
  String get errorGenericTitle => 'No se pudo cargar esta pantalla';

  @override
  String get errorGenericBody =>
      'Tus datos están a salvo. Inténtalo de nuevo y, si sigue pasando, reinicia TaskFlow.';

  @override
  String get errorComponentTitle => 'No se pudo cargar esta parte';

  @override
  String get errorRetry => 'Intentar de nuevo';

  @override
  String get errorRetrying => 'Intentando de nuevo';

  @override
  String get errorGoBack => 'Volver';

  @override
  String get errorWriteFailed =>
      'No se pudo guardar ese cambio. Se restauró lo anterior.';

  @override
  String get undoAction => 'Deshacer';

  @override
  String get undoDone => 'Deshecho.';

  @override
  String get undoChanged =>
      'Ese elemento cambió desde entonces, así que se omitió deshacer.';

  @override
  String get undoExpired => 'Ya es tarde para deshacer eso.';

  @override
  String get undoTagNameTaken =>
      'Ahora existe una etiqueta con ese nombre, así que se omitió deshacer.';

  @override
  String get undoFailed => 'No se pudo deshacer ese cambio.';

  @override
  String get recurrenceTitle => 'Tareas recurrentes';

  @override
  String get remindersChannelName => 'Recordatorios';

  @override
  String get remindersChannelDescription => 'Recordatorios de tareas y hábitos';

  @override
  String get settingsAppearanceTitle => 'Apariencia';

  @override
  String get settingsDataTitle => 'Datos y copias de seguridad';

  @override
  String get settingsDataRowTitle => 'Copias de seguridad e importación';

  @override
  String get settingsDataRowBody =>
      'Haz copias de seguridad, restaura e importa datos de la app anterior.';

  @override
  String get settingsDataRowBackupFailed =>
      'La última copia automática no terminó. Ábrela para ver los detalles.';

  @override
  String get dataBackupBackToSettings => 'Volver a Ajustes';

  @override
  String get dataBackupTitle => 'Datos y copias de seguridad';

  @override
  String get backupSectionTitle => 'Copias de seguridad';

  @override
  String backupLocation(String path) {
    return 'Las copias de seguridad se guardan en este dispositivo, en $path.';
  }

  @override
  String backupKeepNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'TaskFlow conserva las $count copias más recientes.',
      one: 'TaskFlow conserva la copia más reciente.',
    );
    return '$_temp0';
  }

  @override
  String backupLastBackup(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Última copia: $dateString';
  }

  @override
  String get backupNever => 'Aún no hay copias.';

  @override
  String backupNoticeAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'La última copia fue hace $_temp0.';
  }

  @override
  String backupNoticeAgeLocal(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'La última copia fue hace $_temp0. Tus datos solo están en este dispositivo.';
  }

  @override
  String get backupNoticeNeverLocal =>
      'Aún no hay copias. Tus datos solo están en este dispositivo.';

  @override
  String get backupNoticeLater => 'Ahora no';

  @override
  String backupAutoLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: 'día',
    );
    return 'Hacer copia automática cada $_temp0';
  }

  @override
  String backupAutoFailed(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'La copia automática del $dateString no terminó. TaskFlow lo intentará de nuevo mañana.';
  }

  @override
  String get backupNowButton => 'Copiar ahora';

  @override
  String get backupExportButton => 'Exportar a archivo';

  @override
  String get backupRestoreFileButton => 'Restaurar desde archivo';

  @override
  String get backupBusyBackingUp => 'Haciendo la copia';

  @override
  String get backupBusyExporting => 'Preparando la exportación';

  @override
  String get backupBusyRestoring => 'Restaurando. No cierres la app.';

  @override
  String get backupListTitle => 'Copias en este dispositivo';

  @override
  String get backupEmptyTitle => 'Aún no hay copias';

  @override
  String get backupEmptyBody => 'Haz una copia ahora para crear la primera.';

  @override
  String backupEntryWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString a las $timeString';
  }

  @override
  String get backupVerified => 'Verificada';

  @override
  String get backupDamaged => 'Dañada';

  @override
  String get backupRestoreButton => 'Restaurar';

  @override
  String get backupRestoreDamagedReason =>
      'Esta copia está dañada y no se puede restaurar.';

  @override
  String get backupLoadError => 'No se pudo leer la lista de copias.';

  @override
  String sizeBytes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bytes',
      one: '1 byte',
    );
    return '$_temp0';
  }

  @override
  String sizeKilobytes(String value) {
    return '$value KB';
  }

  @override
  String sizeMegabytes(String value) {
    return '$value MB';
  }

  @override
  String get noticeBackedUp => 'Copia guardada.';

  @override
  String get noticeBackupFailed =>
      'No se pudo guardar la copia. Tus datos no cambiaron.';

  @override
  String get noticeExported => 'Copia exportada.';

  @override
  String get noticeExportFailed =>
      'No se pudo guardar el archivo. Elige otra ubicación e inténtalo de nuevo.';

  @override
  String noticeRestored(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros',
      one: '1 registro',
    );
    return 'Se restauró $_temp0 de la copia del $dateString.';
  }

  @override
  String get noticeRestoreFailed =>
      'La restauración no terminó. Tus datos no cambiaron.';

  @override
  String get noticeSafetyFailed =>
      'La restauración se detuvo: antes no se pudo hacer una copia de tus datos actuales. Tus datos no cambiaron.';

  @override
  String get noticeOpenFailed => 'No se pudo abrir el archivo.';

  @override
  String get noticeFileTooLarge =>
      'Ese archivo es demasiado grande para ser una copia de TaskFlow. No se cambió nada.';

  @override
  String get backupRejectCorrupt =>
      'Este archivo está dañado y no se puede leer.';

  @override
  String get backupRejectNotABackup =>
      'Este no es un archivo de copia de seguridad de TaskFlow.';

  @override
  String get backupRejectNewer =>
      'Esta copia la hizo una versión más reciente de TaskFlow. Actualiza la app para restaurarla.';

  @override
  String get backupRejectChecksum =>
      'Esta copia no pasó su verificación de integridad. El archivo está dañado o fue modificado.';

  @override
  String get backupRejectInconsistent =>
      'Esta copia no es compatible con esta versión de TaskFlow.';

  @override
  String get backupRejectRejected => 'No se pudo aplicar esta copia.';

  @override
  String backupRejectedNothingChanged(String reason) {
    return '$reason No se cambió nada.';
  }

  @override
  String get restoreDialogTitle =>
      '¿Reemplazar todos los datos de este dispositivo?';

  @override
  String restoreDialogBody(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros',
      one: '1 registro',
    );
    return 'Todo lo que hay en TaskFlow en este dispositivo se reemplazará con la copia del $dateString, que contiene $_temp0. Lo que hayas agregado o cambiado desde entonces se perderá.';
  }

  @override
  String get restoreDialogSafety =>
      'Antes de reemplazar nada, TaskFlow guarda automáticamente una copia de tus datos actuales, para que puedas volver atrás.';

  @override
  String restoreDialogTypePrompt(String word) {
    return 'Escribe \"$word\" para confirmar';
  }

  @override
  String get restoreConfirmWord => 'restaurar';

  @override
  String get restoreDialogDisabledReason =>
      'Escribe la palabra de arriba para activar este botón.';

  @override
  String get restoreDialogConfirm => 'Reemplazar todos los datos';

  @override
  String get dialogCancel => 'Cancelar';

  @override
  String get importSectionTitle => 'Importar desde el TaskFlow anterior';

  @override
  String get importIntro =>
      'Elige el archivo de exportación de la app anterior. Verás exactamente qué cambiará antes de guardar nada.';

  @override
  String get importChooseButton => 'Elegir archivo';

  @override
  String get importPickerTitle => 'Elige una exportación de TaskFlow';

  @override
  String get importReading => 'Leyendo el archivo';

  @override
  String get importErrNotJson =>
      'Este archivo no es una exportación de TaskFlow: no se pudo leer como JSON.';

  @override
  String get importErrNotGzip =>
      'Este archivo parece comprimido, pero no se pudo descomprimir. Puede estar dañado.';

  @override
  String get importErrNotAnObject =>
      'Este archivo no es una exportación de TaskFlow: no contiene un objeto de datos.';

  @override
  String get importErrMissingVersion =>
      'Este archivo no tiene versión de exportación, así que no es una exportación de TaskFlow.';

  @override
  String get importErrUnsupportedVersion =>
      'Esta exportación tiene una versión que esta app no puede leer. Vuelve a exportar desde la app anterior.';

  @override
  String get importErrMissingTasks =>
      'Este archivo no tiene sección de tareas, así que no es una exportación completa de TaskFlow.';

  @override
  String get importErrWrongCollectionType =>
      'Una sección de este archivo tiene un formato incorrecto. El archivo puede estar dañado.';

  @override
  String get importErrTooLarge =>
      'Este archivo es mucho más grande que cualquier exportación de TaskFlow y no se abrió.';

  @override
  String get importErrUnknown => 'No se pudo abrir el archivo.';

  @override
  String get importErrNothingChanged => 'No se cambió nada.';

  @override
  String get importRunFailedTitle => 'No se pudo iniciar la importación';

  @override
  String get importRunFailedBody =>
      'No se guardó nada. Tus datos no cambiaron. Inténtalo de nuevo y, si sigue pasando, reinicia TaskFlow.';

  @override
  String get importChooseAnother => 'Elegir otro archivo';

  @override
  String get importCheckingTitle => 'Revisando qué cambiaría';

  @override
  String get importCancel => 'Cancelar';

  @override
  String get importPhasePlanning => 'Leyendo registros';

  @override
  String get importPhaseArchiving => 'Guardando una copia del archivo';

  @override
  String get importPhaseWriting => 'Guardando registros';

  @override
  String get importPhaseReconciling => 'Revisando los saldos de las cuentas';

  @override
  String get importPhaseCommitting => 'Terminando';

  @override
  String importProgressCount(int done, int total) {
    return '$done de $total';
  }

  @override
  String get importReviewTitle => 'Listo para importar';

  @override
  String importFileLine(String name, String size) {
    return '$name, $size';
  }

  @override
  String importExportedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Exportado el $dateString';
  }

  @override
  String importExportVersion(int version) {
    return 'Versión de exportación $version';
  }

  @override
  String importReadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros en el archivo',
      one: '1 registro en el archivo',
    );
    return '$_temp0';
  }

  @override
  String importDeferred(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros pertenecen',
      one: '1 registro pertenece',
    );
    return '$_temp0 a funciones que llegarán en una fase posterior. Se quedan en tu archivo original y todavía no se importan.';
  }

  @override
  String get importChangesTitle => 'Qué cambiará';

  @override
  String get importRecordsTitle => 'Registros';

  @override
  String importCountNew(int count) {
    return '$count nuevos';
  }

  @override
  String importCountUpdated(int count) {
    return '$count actualizados';
  }

  @override
  String importCountUnchanged(int count) {
    return '$count sin cambios';
  }

  @override
  String importCountSkipped(int count) {
    return '$count omitidos';
  }

  @override
  String importWarningsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count advertencias',
      one: '1 advertencia',
      zero: 'Sin advertencias',
    );
    return '$_temp0';
  }

  @override
  String importWarningsMore(int count) {
    return 'y $count más, en el informe guardado';
  }

  @override
  String importMissingFromFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count registros importados antes no están en este archivo. Se conservan.',
      one: '1 registro importado antes no está en este archivo. Se conserva.',
    );
    return '$_temp0';
  }

  @override
  String get importAllUnchangedTitle => 'Todo ya está importado';

  @override
  String importAllUnchangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los $count registros',
      one: 'El único registro',
    );
    return '$_temp0 de este archivo ya están en TaskFlow y no cambiaron. No hay nada que importar.';
  }

  @override
  String get importNothingNewTitle => 'No hay nada nuevo que importar';

  @override
  String get importNothingNewBody =>
      'Todos los registros de este archivo ya están en TaskFlow, o se eliminaron o cambiaron aquí y se dejan como están.';

  @override
  String get importConfirmButton => 'Importar';

  @override
  String get importDoneButton => 'Listo';

  @override
  String get importConfirmTitle => '¿Importar a TaskFlow?';

  @override
  String importConfirmBody(int created, int updated) {
    String _temp0 = intl.Intl.pluralLogic(
      created,
      locale: localeName,
      other: '$created registros nuevos',
      one: '1 registro nuevo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      updated,
      locale: localeName,
      other: '$updated registros actualizados',
      one: '1 registro actualizado',
    );
    return 'Se guardarán $_temp0 y $_temp1. Tus datos existentes se mantienen. Si algo sale mal, no se guarda nada.';
  }

  @override
  String get importRunningTitle => 'Importando';

  @override
  String get importResultDoneTitle => 'Importación terminada';

  @override
  String get importResultDoneBody => 'Tus datos están guardados.';

  @override
  String get importResultFailedTitle => 'La importación falló';

  @override
  String get importResultFailedBody =>
      'No se guardó nada. Tus datos no cambiaron.';

  @override
  String get importResultCancelledTitle => 'Importación cancelada';

  @override
  String get importResultCancelledBody =>
      'No se guardó nada. Tus datos no cambiaron.';

  @override
  String get importBlockedTitle =>
      'Importación detenida: los saldos no coinciden';

  @override
  String importBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cuentas tienen saldos que no coinciden',
      one: '1 cuenta tiene un saldo que no coincide',
    );
    return '$_temp0 con la app anterior. No se guardó nada.';
  }

  @override
  String get importBlockedHelp =>
      'Normalmente un registro de la app anterior no se pudo importar con exactitud, por ejemplo un monto con fracciones de centavo. Cierra esto y corrígelo en la app anterior o, si entiendes la diferencia, importa de todos modos.';

  @override
  String get importBlockedClose => 'Cerrar';

  @override
  String get importOverrideButton => 'Importar de todos modos';

  @override
  String get importOverrideTitle => '¿Importar aunque los saldos no coincidan?';

  @override
  String get importOverrideBody =>
      'Después de esta importación, los saldos marcados como no coincidentes serán distintos de los de la app anterior. Se guardan tal como están y el informe registra que tú lo elegiste. No es la opción recomendada.';

  @override
  String get importOverrideAck =>
      'Entiendo que los saldos no coincidirán con la app anterior';

  @override
  String get importOverrideDisabledReason =>
      'Marca la casilla de arriba para activar este botón.';

  @override
  String get importOverrideConfirm => 'Importar de todos modos';

  @override
  String get reconTitle => 'Saldos de las cuentas';

  @override
  String reconAccountFallback(int number) {
    return 'Cuenta $number';
  }

  @override
  String get reconStatusMatch => 'Coincide con la app anterior';

  @override
  String get reconStatusDrift =>
      'Coincide, pero el saldo guardado de la app anterior estaba desfasado';

  @override
  String get reconStatusMismatch => 'No coincide con la app anterior';

  @override
  String get reconStatusMismatchRounding =>
      'No coincide: diferencia de redondeo';

  @override
  String reconDetail(String tf, String old) {
    return 'TaskFlow $tf. Los registros de la app anterior suman $old.';
  }

  @override
  String reconDetailDrift(String tf, String stored, String old) {
    return 'TaskFlow $tf. La app anterior mostraba $stored, pero sus propios registros suman $old.';
  }

  @override
  String get reconUnknown => 'un monto que no se pudo calcular';

  @override
  String reconSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudieron importar $count registros de esta cuenta.',
      one: 'No se pudo importar 1 registro de esta cuenta.',
    );
    return '$_temp0';
  }

  @override
  String get reportSaveJson => 'Guardar informe (JSON)';

  @override
  String get reportSaveText => 'Guardar informe (texto)';

  @override
  String get reportSavePickerTitle => 'Guardar el informe de importación';

  @override
  String get reportSaved => 'Informe guardado.';

  @override
  String get reportSaveFailed => 'No se pudo guardar el informe.';

  @override
  String get tableAreas => 'Áreas';

  @override
  String get tableProjects => 'Proyectos';

  @override
  String get tableTasks => 'Tareas';

  @override
  String get tableSubtasks => 'Subtareas';

  @override
  String get tableTags => 'Etiquetas';

  @override
  String get tableTaskTags => 'Vínculos de etiquetas';

  @override
  String get tableRecurrenceRules => 'Reglas de repetición';

  @override
  String get tableRecurrenceOverrides => 'Excepciones de repetición';

  @override
  String get tableHabits => 'Hábitos';

  @override
  String get tableHabitCompletions => 'Registros de hábitos';

  @override
  String get tableHabitSkips => 'Hábitos omitidos';

  @override
  String get tableAccounts => 'Cuentas';

  @override
  String get tableFinanceCategories => 'Categorías de finanzas';

  @override
  String get tableTransactions => 'Transacciones';

  @override
  String get tableTransfers => 'Transferencias';

  @override
  String get tasklistTitle => 'Tareas';

  @override
  String get tasklistTabsLabel => 'Vistas inteligentes';

  @override
  String get tasklistTabAll => 'Todas';

  @override
  String get tasklistTabInbox => 'Bandeja de entrada';

  @override
  String get tasklistTabToday => 'Hoy';

  @override
  String get tasklistTabUpcoming => 'Próximas';

  @override
  String get tasklistTabAnytime => 'Cuando sea';

  @override
  String get tasklistTabSomeday => 'Algún día';

  @override
  String get tasklistSearchHint => 'Buscar tareas';

  @override
  String get tasklistSearchLabel => 'Buscar tareas en esta vista';

  @override
  String get tasklistSearchClear => 'Borrar búsqueda';

  @override
  String get tasklistFilterProject => 'Proyecto';

  @override
  String get tasklistFilterTag => 'Etiqueta';

  @override
  String get tasklistFilterPriority => 'Prioridad';

  @override
  String get tasklistFilterStatus => 'Estado';

  @override
  String tasklistFilterProjectActive(String name) {
    return 'Proyecto: $name';
  }

  @override
  String tasklistFilterTagActive(String name) {
    return 'Etiqueta: $name';
  }

  @override
  String tasklistFilterPriorityActive(String names) {
    return 'Prioridad: $names';
  }

  @override
  String tasklistFilterStatusActive(String names) {
    return 'Estado: $names';
  }

  @override
  String tasklistFilterRemove(String filter) {
    return 'Quitar filtro de $filter';
  }

  @override
  String get tasklistFilterClearAll => 'Borrar filtros';

  @override
  String get tasklistFilters => 'Filtros';

  @override
  String tasklistFiltersCount(int count) {
    return 'Filtros ($count)';
  }

  @override
  String get tasklistMoreMenu => 'Más opciones de tareas';

  @override
  String get tasklistNoProject => 'Sin proyecto';

  @override
  String get tasklistNoTag => 'Sin etiqueta';

  @override
  String get tasklistPickerSearch => 'Buscar';

  @override
  String get tasklistPickerSearchLabel => 'Buscar en la lista';

  @override
  String get tasklistPickerNoResults => 'Nada coincide con esa búsqueda.';

  @override
  String get tasklistPickerEmpty => 'Todavía no hay nada que elegir.';

  @override
  String get tasklistPickerDone => 'Listo';

  @override
  String get tasklistPickProjectLabel => 'Elige un proyecto';

  @override
  String get tasklistPickTag => 'Elige una etiqueta';

  @override
  String get tasklistPickPriority => 'Elige una prioridad';

  @override
  String get tasklistPickStatus => 'Elige un estado';

  @override
  String get tasklistStatusCompleted => 'Completada';

  @override
  String get tasklistStatusInProgress => 'En curso';

  @override
  String get tasklistStatusPending => 'Pendiente';

  @override
  String get tasklistStatusNotStarted => 'Sin empezar';

  @override
  String get tasklistStatusOnHold => 'En pausa';

  @override
  String get tasklistStatusCancelled => 'Cancelada';

  @override
  String tasklistSortBy(String name) {
    return 'Orden: $name';
  }

  @override
  String get tasklistSortMenu => 'Criterio de orden';

  @override
  String get tasklistSortManual => 'Manual';

  @override
  String get tasklistSortDue => 'Fecha de vencimiento';

  @override
  String get tasklistSortPriority => 'Prioridad';

  @override
  String get tasklistSortTitle => 'Título';

  @override
  String get tasklistSortEdited => 'Editadas recientemente';

  @override
  String tasklistGroupBy(String name) {
    return 'Agrupar: $name';
  }

  @override
  String get tasklistGroupMenu => 'Agrupación';

  @override
  String get tasklistGroupNone => 'Ninguna';

  @override
  String get tasklistGroupDue => 'Fecha de vencimiento';

  @override
  String get tasklistGroupProject => 'Proyecto';

  @override
  String get tasklistGroupPriority => 'Prioridad';

  @override
  String get tasklistGroupTag => 'Etiqueta';

  @override
  String get tasklistGroupOverdue => 'Atrasadas';

  @override
  String get tasklistGroupToday => 'Hoy';

  @override
  String get tasklistGroupTomorrow => 'Mañana';

  @override
  String get tasklistGroupThisWeek => 'Esta semana';

  @override
  String get tasklistGroupLater => 'Más adelante';

  @override
  String get tasklistGroupNoDate => 'Sin fecha';

  @override
  String tasklistCollapseGroup(String name) {
    return 'Contraer $name';
  }

  @override
  String tasklistExpandGroup(String name) {
    return 'Expandir $name';
  }

  @override
  String get tasklistDensityCompact => 'Usar filas compactas';

  @override
  String get tasklistDensityComfortable => 'Usar filas cómodas';

  @override
  String get tasklistAddLabel => 'Agregar una tarea';

  @override
  String get tasklistAddButton => 'Agregar';

  @override
  String get tasklistAddFailed => 'No se pudo agregar la tarea.';

  @override
  String get tasklistAddHint => 'Agrega una tarea a tu bandeja de entrada';

  @override
  String get tasklistAddHintToday => 'Agrega una tarea para hoy';

  @override
  String get tasklistAddHintUpcoming => 'Agrega una tarea para mañana';

  @override
  String get tasklistAddHintAnytime => 'Agrega una tarea para después';

  @override
  String get tasklistAddHintSomeday => 'Agrega una tarea para algún día';

  @override
  String get tasklistAddHintInbox => 'Agrega una tarea a tu bandeja de entrada';

  @override
  String get tasklistDueToday => 'Hoy';

  @override
  String get tasklistDueTomorrow => 'Mañana';

  @override
  String tasklistDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En $count días',
      one: 'En $count día',
    );
    return '$_temp0';
  }

  @override
  String tasklistDueOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días de atraso',
      one: '$count día de atraso',
    );
    return '$_temp0';
  }

  @override
  String tasklistEstimateH(int hours) {
    return '$hours h';
  }

  @override
  String tasklistEstimateM(int minutes) {
    return '$minutes min';
  }

  @override
  String tasklistEstimateHM(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String tasklistMoreTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiquetas más',
      one: '$count etiqueta más',
    );
    return '$_temp0';
  }

  @override
  String tasklistSubtasksDone(int done, int total) {
    return '$done de $total subtareas hechas';
  }

  @override
  String get tasklistPinned => 'Fijada';

  @override
  String get tasklistCompleted => 'Completada';

  @override
  String tasklistCompleteLabel(String title) {
    return 'Completar $title';
  }

  @override
  String tasklistReopenLabel(String title) {
    return 'Reabrir $title';
  }

  @override
  String tasklistSelectLabel(String title) {
    return 'Seleccionar $title';
  }

  @override
  String tasklistDragHandle(String title) {
    return 'Arrastra para reordenar $title';
  }

  @override
  String get tasklistMore => 'Más acciones';

  @override
  String get tasklistRowMenu => 'Acciones de la tarea';

  @override
  String get tasklistActionOpen => 'Abrir';

  @override
  String get tasklistActionComplete => 'Completar';

  @override
  String get tasklistActionReopen => 'Reabrir';

  @override
  String get tasklistActionDue => 'Fijar fecha de vencimiento';

  @override
  String get tasklistActionPriority => 'Fijar prioridad';

  @override
  String get tasklistActionProject => 'Mover a un proyecto';

  @override
  String get tasklistActionTag => 'Agregar etiqueta';

  @override
  String get tasklistActionPin => 'Fijar';

  @override
  String get tasklistActionUnpin => 'Desfijar';

  @override
  String get tasklistActionSomeday => 'Mover a Algún día';

  @override
  String get tasklistActionUnSomeday => 'Sacar de Algún día';

  @override
  String get tasklistActionDuplicate => 'Duplicar';

  @override
  String get tasklistActionMoveUp => 'Subir';

  @override
  String get tasklistActionMoveDown => 'Bajar';

  @override
  String get tasklistActionSelect => 'Seleccionar';

  @override
  String get tasklistActionDelete => 'Eliminar';

  @override
  String get tasklistMoveUnavailable =>
      'No hay otra tarea del mismo proyecto con la que cambiar de lugar.';

  @override
  String get tasklistCompletedToast => 'Tarea completada.';

  @override
  String get tasklistReopenedToast => 'Tarea reabierta.';

  @override
  String get tasklistPinnedToast => 'Tarea fijada.';

  @override
  String get tasklistUnpinned => 'Tarea desfijada.';

  @override
  String get tasklistDuplicated => 'Tarea duplicada.';

  @override
  String tasklistDueSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fecha de vencimiento actualizada en $count tareas.',
      one: 'Fecha de vencimiento actualizada en $count tarea.',
    );
    return '$_temp0';
  }

  @override
  String tasklistPrioritySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Prioridad actualizada en $count tareas.',
      one: 'Prioridad actualizada en $count tarea.',
    );
    return '$_temp0';
  }

  @override
  String tasklistProjectSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Proyecto actualizado en $count tareas.',
      one: 'Proyecto actualizado en $count tarea.',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedaySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas movidas a Algún día.',
      one: '$count tarea movida a Algún día.',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedayCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas sacadas de Algún día.',
      one: '$count tarea sacada de Algún día.',
    );
    return '$_temp0';
  }

  @override
  String tasklistBulkCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas completadas.',
      one: '$count tarea completada.',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Etiqueta agregada a $count tareas.',
      one: 'Etiqueta agregada a $count tarea.',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Etiqueta quitada de $count tareas.',
      one: 'Etiqueta quitada de $count tarea.',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas eliminadas.',
      one: '$count tarea eliminada.',
    );
    return '$_temp0';
  }

  @override
  String tasklistSelectedCount(int count) {
    return '$count seleccionadas';
  }

  @override
  String get tasklistSelectionClear => 'Borrar selección';

  @override
  String get tasklistSelectMenu => 'Seleccionar';

  @override
  String get tasklistSelectAll => 'Seleccionar todas las visibles';

  @override
  String get tasklistSelectInvert => 'Invertir selección';

  @override
  String get tasklistSelectNone => 'No seleccionar ninguna';

  @override
  String get tasklistBulkMore => 'Más acciones en bloque';

  @override
  String get tasklistBulkComplete => 'Completar';

  @override
  String get tasklistBulkDue => 'Vencimiento';

  @override
  String get tasklistBulkPriority => 'Prioridad';

  @override
  String get tasklistBulkProject => 'Proyecto';

  @override
  String get tasklistBulkAddTag => 'Agregar etiqueta';

  @override
  String get tasklistBulkRemoveTag => 'Quitar etiqueta';

  @override
  String get tasklistBulkSomeday => 'Algún día';

  @override
  String get tasklistBulkDelete => 'Eliminar';

  @override
  String tasklistBulkPartial(int updated, int total, int failed) {
    return '$updated de $total actualizadas, $failed con error';
  }

  @override
  String get tasklistCancel => 'Cancelar';

  @override
  String get tasklistDeleteConfirm => 'Eliminar';

  @override
  String tasklistDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count tareas?',
      one: '¿Eliminar esta tarea?',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se eliminarán estas tareas y lo que les pertenece. Puedes deshacerlo durante un rato.',
      one:
          'Se eliminarán la tarea y lo que le pertenece. Puedes deshacerlo durante un rato.',
    );
    return '$_temp0';
  }

  @override
  String get tasklistDeleteTasks => 'Tareas';

  @override
  String get tasklistDeleteSubtasks => 'Subtareas';

  @override
  String get tasklistDeleteTagLinks => 'Vínculos de etiquetas';

  @override
  String get tasklistDeleteRules => 'Reglas de repetición';

  @override
  String tasklistFailTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas no se cambiaron',
      one: '1 tarea no se cambió',
    );
    return '$_temp0';
  }

  @override
  String get tasklistFailAllOrNothing =>
      'No se pudo guardar el cambio, así que no se modificó ninguna tarea.';

  @override
  String tasklistFailSummary(int updated, int total, int failed) {
    return '$updated de $total actualizadas, $failed con error.';
  }

  @override
  String tasklistFailRow(String title, String reason) {
    return '$title: $reason';
  }

  @override
  String get tasklistFailNotFound => 'ya no existe';

  @override
  String get tasklistFailProject => 'el proyecto ya no existe';

  @override
  String get tasklistFailRolledBack => 'el cambio se revirtió';

  @override
  String get tasklistFailUnknownTask => 'Tarea desconocida';

  @override
  String tasklistFailMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count más',
      one: 'y 1 más',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyFirstTitle => 'Aún no hay tareas';

  @override
  String get tasklistEmptyFirst =>
      'Agrega tu primera tarea arriba o captura una con Ctrl+N.';

  @override
  String get tasklistEmptyFirstTouch =>
      'Agrega tu primera tarea arriba o toca el botón de captura.';

  @override
  String get tasklistEmptyFirstAction => 'Capturar una tarea';

  @override
  String get tasklistEmptyNoResultsTitle => 'Ninguna tarea coincide';

  @override
  String get tasklistEmptyNoResults =>
      'Nada en esta vista coincide con la búsqueda y los filtros.';

  @override
  String tasklistEmptyHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tus filtros ocultan $count tareas.',
      one: 'Tus filtros ocultan 1 tarea.',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyTodayDoneTitle => 'Todo listo por hoy';

  @override
  String get tasklistEmptyTodayDone => 'Todo lo que vencía está terminado.';

  @override
  String get tasklistEmptyTodayTitle => 'No vence nada hoy';

  @override
  String get tasklistEmptyToday =>
      'Ninguna tarea vence hoy y ninguna está atrasada.';

  @override
  String get tasklistEmptyInboxTitle => 'La bandeja está vacía';

  @override
  String get tasklistEmptyInbox =>
      'Las tareas que agregues sin fecha ni proyecto llegan aquí.';

  @override
  String get tasklistEmptyUpcomingTitle => 'Nada a la vista';

  @override
  String get tasklistEmptyUpcoming =>
      'Las tareas que vencen en los próximos 30 días aparecen aquí.';

  @override
  String get tasklistEmptyAnytimeTitle => 'Nada para después';

  @override
  String get tasklistEmptyAnytime =>
      'Las tareas sin fecha límite cercana aparecen aquí.';

  @override
  String get tasklistEmptySomedayTitle => 'Nada en espera';

  @override
  String get tasklistEmptySomeday =>
      'Las tareas que muevas a Algún día esperan aquí, sin presión.';

  @override
  String get tasklistEmptyAllTitle => 'No hay tareas abiertas';

  @override
  String get tasklistEmptyAll => 'Todas tus tareas están terminadas.';

  @override
  String get tasklistDatePrevMonth => 'Mes anterior';

  @override
  String get tasklistDateNextMonth => 'Mes siguiente';

  @override
  String get tasklistDateToday => 'Hoy';

  @override
  String get tasklistDateTomorrow => 'Mañana';

  @override
  String get tasklistDateNextWeek => 'Próxima semana';

  @override
  String get tasklistDateWeekend => 'Fin de semana';

  @override
  String get tasklistDateNone => 'Sin fecha';

  @override
  String get tasklistDateHasTasks => 'tiene tareas';

  @override
  String get tasklistDateTodayMarker => 'hoy';

  @override
  String get tasklistDatePickerLabel => 'Elige una fecha';

  @override
  String tasklistSelectedOfVisible(int count, int visible) {
    return '$count seleccionadas de $visible visibles';
  }

  @override
  String tasklistUndoPartial(int reverted, int skipped, String titles) {
    return '$reverted revertidas, $skipped omitidas: $titles';
  }

  @override
  String tasklistUndoSkippedTitles(String titles, int count) {
    return '$titles y $count más';
  }

  @override
  String get legacyExportTitle => 'Exportar para la app anterior';

  @override
  String get legacyExportIntro =>
      'Guarda tus tareas, subtareas, proyectos, áreas y tareas repetitivas en el formato de la app web anterior de TaskFlow, para que puedas abrirlos allí.';

  @override
  String get legacyExportMergeWarning =>
      'En la app anterior elige Combinar, nunca Reemplazar. Reemplazar borra primero todo lo que hay en la app anterior, incluidos los datos que este archivo no contiene (hábitos, notas, dinero y más).';

  @override
  String get legacyExportLimits =>
      'Combinar solo agrega y actualiza. Lo que hayas eliminado aquí se queda en la app anterior. Las tareas repetitivas con fecha de fin o con un número de repeticiones siguen repitiéndose allí, porque la app anterior no tiene condición de fin.';

  @override
  String get legacyExportButton => 'Exportar para la app anterior';

  @override
  String get legacyExportGzipButton => 'Exportar comprimido (.gz)';

  @override
  String get legacyExportWorking => 'Preparando la exportación';

  @override
  String get legacyExportWorkingCaption =>
      'Leyendo tus tareas. No se cambia nada.';

  @override
  String legacyExportSaved(
      int tasks, int subtasks, int repeating, int organisation) {
    return 'Se guardaron $tasks tareas, $subtasks subtareas, $repeating tareas repetitivas y $organisation proyectos y áreas. Importa el archivo en la app anterior con Combinar.';
  }

  @override
  String legacyExportEndConditions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tareas repetitivas tienen una condición de fin que la app anterior no puede conservar.',
      one:
          '1 tarea repetitiva tiene una condición de fin que la app anterior no puede conservar.',
    );
    return '$_temp0';
  }

  @override
  String get legacyExportFailed =>
      'No se pudo guardar la exportación. Tus datos no cambiaron.';

  @override
  String get legacyExportConfirmTitle => '¿Exportar para la app anterior?';

  @override
  String get legacyExportConfirmBody =>
      'En la app anterior elige Combinar, nunca Reemplazar. Reemplazar borra todo lo que tiene la app anterior y este archivo no contiene (hábitos, finanzas, notas y más).';

  @override
  String get legacyExportConfirmFileName =>
      'El nombre del archivo incluye MERGE-ONLY como recordatorio.';

  @override
  String legacyExportConfirmLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Última exportación para la app anterior: $dateString.';
  }

  @override
  String get legacyExportConfirmNever =>
      'Todavía no has exportado para la app anterior desde este dispositivo.';

  @override
  String get legacyExportConfirmButton => 'Exportar, elegiré Combinar';

  @override
  String get legacyExportCancel => 'Cancelar exportación';

  @override
  String legacyExportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se omitieron $count filas porque sobrescribirían campos de la app anterior.',
      one: 'Se omitió 1 fila porque sobrescribiría campos de la app anterior.',
    );
    return '$_temp0';
  }

  @override
  String get reminderNotificationBody => 'Recordatorio';

  @override
  String get reminderActionDone => 'Marcar como hecha';

  @override
  String get reminderActionSnooze => 'Posponer 10 min';

  @override
  String get taskFormTitleNew => 'Nueva tarea';

  @override
  String get taskFormTitleEdit => 'Editar tarea';

  @override
  String get taskFormGoneTitle => 'Esta tarea ya no está aquí';

  @override
  String get taskFormGoneBody =>
      'Puede que se haya eliminado. No se cambió nada.';

  @override
  String get taskFormFieldTitle => 'Título';

  @override
  String get taskFormFieldNotes => 'Notas';

  @override
  String get taskFormFieldProject => 'Proyecto';

  @override
  String get taskFormFieldTags => 'Etiquetas';

  @override
  String get taskFormFieldStatus => 'Estado';

  @override
  String get taskFormFieldPriority => 'Prioridad';

  @override
  String get taskFormFieldDueDate => 'Fecha de vencimiento';

  @override
  String get taskFormFieldDueTime => 'Hora de vencimiento';

  @override
  String get taskFormFieldStartDate => 'Fecha de inicio';

  @override
  String get taskFormFieldEstimate => 'Estimación';

  @override
  String get taskFormFieldReminders => 'Recordatorios';

  @override
  String get taskFormFieldRepeat => 'Repetir';

  @override
  String get taskFormFieldSubtasks => 'Subtareas';

  @override
  String get taskFormRequired => 'Obligatorio';

  @override
  String get taskFormTitleHint => '¿Qué hay que hacer?';

  @override
  String get taskFormNotesHint => 'Agrega notas';

  @override
  String get taskFormProjectHint => 'Sin proyecto';

  @override
  String get taskFormTagsHint => 'Agrega etiquetas';

  @override
  String get taskFormDateHint => 'Sin fecha';

  @override
  String get taskFormTimeHint => 'Sin hora';

  @override
  String get taskFormEstimateHint => 'Por ejemplo, 1 h 30 min';

  @override
  String get taskFormStatusNotStarted => 'Sin empezar';

  @override
  String get taskFormStatusInProgress => 'En curso';

  @override
  String get taskFormStatusPending => 'Pendiente';

  @override
  String get taskFormStatusOnHold => 'En pausa';

  @override
  String get taskFormStatusCompleted => 'Completada';

  @override
  String get taskFormStatusCancelled => 'Cancelada';

  @override
  String get taskFormErrTitleBlank => 'Ponle un título a la tarea.';

  @override
  String taskFormErrTitleTooLong(int max) {
    return 'Los títulos pueden tener hasta $max caracteres.';
  }

  @override
  String get taskFormErrDueBeforeStart =>
      'La fecha de vencimiento es anterior a la de inicio.';

  @override
  String get taskFormErrEstimateTooLong =>
      'Una estimación puede ser de hasta 7 días.';

  @override
  String get taskFormErrEstimateInvalid =>
      'Escribe un tiempo como 45m o 1h 30m.';

  @override
  String taskFormErrSubtaskTooLong(int max) {
    return 'Los títulos de subtareas pueden tener hasta $max caracteres.';
  }

  @override
  String get taskFormErrReminderNeedsDue =>
      'Fija una fecha de vencimiento para este recordatorio.';

  @override
  String get taskFormErrReminderIncomplete => 'Elige una fecha y una hora.';

  @override
  String get taskFormDueTimeNeedsDate =>
      'Primero fija una fecha de vencimiento.';

  @override
  String get taskFormSave => 'Guardar';

  @override
  String get taskFormSaveAndAdd => 'Guardar y agregar otra';

  @override
  String get taskFormCancel => 'Cancelar';

  @override
  String get taskFormSaveDisabledTitle => 'Agrega un título para guardar.';

  @override
  String get taskFormSaveDisabledFix =>
      'Corrige los campos resaltados para guardar.';

  @override
  String get taskFormSaveDisabledNoChange => 'No hay cambios que guardar.';

  @override
  String get taskFormToastCreated => 'Tarea agregada.';

  @override
  String get taskFormToastUpdated => 'Tarea actualizada.';

  @override
  String get taskFormToastDuplicated => 'Tarea duplicada.';

  @override
  String get taskFormToastDeleted => 'Tarea eliminada.';

  @override
  String get taskFormSaveFailed =>
      'No se pudo guardar la tarea. Tus ediciones siguen aquí.';

  @override
  String get taskFormProjectGone =>
      'Ese proyecto ya no existe. Elige otro; tus ediciones siguen aquí.';

  @override
  String get taskFormTagGone =>
      'Una etiqueta que elegiste ya no existe. Elige de nuevo; tus ediciones siguen aquí.';

  @override
  String get taskFormTaskDeleted =>
      'Esta tarea se eliminó en otro lugar, así que no se pudo guardar.';

  @override
  String get taskFormDelete => 'Eliminar tarea';

  @override
  String get taskFormDeleteTitle => '¿Eliminar esta tarea?';

  @override
  String taskFormDeleteMessage(String title) {
    return 'Se eliminará “$title” y lo que le pertenece.';
  }

  @override
  String get taskFormDeleteTask => 'Tarea';

  @override
  String get taskFormDeleteSubtasks => 'Subtareas';

  @override
  String get taskFormDeleteTags => 'Vínculos de etiquetas';

  @override
  String get taskFormDeleteReminders => 'Recordatorios';

  @override
  String get taskFormDeleteRules => 'Reglas de repetición';

  @override
  String get taskFormDeleteOther => 'Otros elementos';

  @override
  String get taskFormDeleteConfirm => 'Eliminar';

  @override
  String get taskFormDeleteFailed => 'No se pudo eliminar la tarea.';

  @override
  String get taskFormDuplicate => 'Duplicar';

  @override
  String get taskFormDuplicateDisabled => 'Primero guarda tus cambios.';

  @override
  String get taskFormDuplicateFailed => 'No se pudo duplicar la tarea.';

  @override
  String get taskFormSubtaskHint => 'Agrega una subtarea';

  @override
  String get taskFormSubtaskAdd => 'Agregar';

  @override
  String get taskFormSubtaskTitle => 'Título de la subtarea';

  @override
  String get taskFormSubtaskDone => 'Hecha';

  @override
  String get taskFormSubtaskRemove => 'Quitar subtarea';

  @override
  String get taskFormSubtaskUp => 'Subir subtarea';

  @override
  String get taskFormSubtaskDown => 'Bajar subtarea';

  @override
  String get taskFormReminderAdd => 'Agregar recordatorio';

  @override
  String get taskFormReminderRemove => 'Quitar recordatorio';

  @override
  String get taskFormReminderAtDue => 'A la hora de vencimiento';

  @override
  String get taskFormReminderBeforeDue => 'Antes del vencimiento';

  @override
  String get taskFormReminderAbsolute => 'A una hora fija';

  @override
  String get taskFormReminderMode => 'Tipo de recordatorio';

  @override
  String get taskFormReminderOffset => 'Cuánto antes';

  @override
  String get taskFormReminderDate => 'Fecha del recordatorio';

  @override
  String get taskFormReminderTime => 'Hora del recordatorio';

  @override
  String taskFormOffsetMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos antes',
      one: '$count minuto antes',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas antes',
      one: '$count hora antes',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días antes',
      one: '$count día antes',
    );
    return '$_temp0';
  }

  @override
  String get taskFormRepeatNone => 'No se repite';

  @override
  String get taskFormRepeatPaused => 'En pausa';

  @override
  String get taskFormRepeatEdit => 'Editar repetición';

  @override
  String get taskFormRepeatDisabledNew =>
      'Primero guarda la tarea y luego define cómo se repite.';

  @override
  String get taskFormRepeatDisabledLater =>
      'Editar repeticiones desde aquí llegará con la actualización de tareas recurrentes.';

  @override
  String get taskFormSomeday => 'Algún día';

  @override
  String get taskFormPinned => 'Fijada';

  @override
  String get taskFormMoreShow => 'Más opciones';

  @override
  String get taskFormMoreHide => 'Menos opciones';

  @override
  String get taskFormProjectSearch => 'Buscar proyectos';

  @override
  String get taskFormProjectNoResults => 'Ningún proyecto coincide.';

  @override
  String get taskFormProjectEmpty =>
      'Aún no hay proyectos. Escribe un nombre para crear uno.';

  @override
  String get taskFormProjectPicker => 'Elige un proyecto';

  @override
  String get taskFormProjectLoading => 'Cargando proyectos';

  @override
  String get taskFormProjectNone => 'Sin proyecto';

  @override
  String taskFormProjectCreate(String name) {
    return 'Crear proyecto “$name”';
  }

  @override
  String get taskFormProjectCreateFailed => 'No se pudo crear el proyecto.';

  @override
  String taskFormProjectExists(String name) {
    return 'Ya existe un proyecto llamado “$name”.';
  }

  @override
  String get taskFormTagSearch => 'Buscar etiquetas';

  @override
  String get taskFormTagNoResults => 'Ninguna etiqueta coincide.';

  @override
  String get taskFormTagEmpty =>
      'Aún no hay etiquetas. Escribe un nombre para crear una.';

  @override
  String get taskFormTagPicker => 'Elige etiquetas';

  @override
  String get taskFormTagLoading => 'Cargando etiquetas';

  @override
  String taskFormTagCreate(String name) {
    return 'Crear etiqueta “$name”';
  }

  @override
  String get taskFormTagCreateFailed => 'No se pudo crear la etiqueta.';

  @override
  String taskFormTagExists(String name) {
    return 'Ya existe una etiqueta llamada “$name”.';
  }

  @override
  String get taskFormPickerClose => 'Cerrar';

  @override
  String get taskFormPickerDone => 'Listo';

  @override
  String taskFormMonthTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String taskFormDayName(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.yMMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String taskFormDateValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get taskFormDatePrev => 'Mes anterior';

  @override
  String get taskFormDateNext => 'Mes siguiente';

  @override
  String get taskFormDateToday => 'Hoy';

  @override
  String get taskFormDateTomorrow => 'Mañana';

  @override
  String get taskFormDateNextWeek => 'Próxima semana';

  @override
  String get taskFormDateWeekend => 'Este fin de semana';

  @override
  String get taskFormDateClear => 'Sin fecha';

  @override
  String get taskFormDateHasTasks => 'tiene tareas';

  @override
  String get taskFormDateTodayMarker => 'hoy';

  @override
  String get taskFormDatePicker => 'Elige una fecha';

  @override
  String get taskFormTimeEntry => 'Hora';

  @override
  String get taskFormTimeEntryHint => 'Escribe una hora, por ejemplo 9:30';

  @override
  String get taskFormTimeInvalid => 'Eso no es una hora.';

  @override
  String get taskFormTimeClear => 'Sin hora';

  @override
  String get taskFormTimePicker => 'Elige una hora';

  @override
  String get taskFormConflictTitle => 'Esta tarea se cambió en otro lugar';

  @override
  String get taskFormConflictBody =>
      'Cambió después de que la abrieras. Recarga para ver la última versión y descartar tus ediciones, o guarda las tuyas encima.';

  @override
  String get taskFormConflictReload => 'Recargar';

  @override
  String get taskFormConflictOverwrite => 'Guardar la mía de todos modos';

  @override
  String get taskFormSomedayNote =>
      'Las tareas de Algún día no aparecen en Hoy ni en Próximas, aunque tengan fecha.';

  @override
  String get captureTitle => 'Captura rápida';

  @override
  String get captureInputLabel => 'Título de la tarea';

  @override
  String get captureInputHint => '¿Qué hay que hacer?';

  @override
  String get captureAdd => 'Agregar tarea';

  @override
  String get captureClose => 'Cerrar';

  @override
  String get captureMore => 'Más opciones';

  @override
  String get captureKeys =>
      'Enter agrega y mantiene esto abierto. Ctrl+Enter agrega y cierra. Esc cierra.';

  @override
  String get captureDueToday => 'Hoy';

  @override
  String get captureDueTomorrow => 'Mañana';

  @override
  String get captureDuePick => 'Elegir fecha';

  @override
  String get captureProject => 'Proyecto';

  @override
  String get capturePriority => 'Prioridad';

  @override
  String get captureTags => 'Etiquetas';

  @override
  String get captureDestinationInbox => 'Va a tu bandeja de entrada';

  @override
  String captureDestinationProject(String name) {
    return 'Va a $name';
  }

  @override
  String get captureBlank => 'Escribe un título para agregar la tarea.';

  @override
  String captureAdded(String title) {
    return 'Se agregó “$title”.';
  }

  @override
  String get captureFailed =>
      'No se pudo agregar la tarea. Lo que escribiste sigue aquí.';

  @override
  String get captureSticky => 'Recordar proyecto y prioridad';

  @override
  String get projectsTitle => 'Proyectos';

  @override
  String get projectsAdd => 'Agregar proyecto';

  @override
  String get projectsAreasLink => 'Áreas';

  @override
  String get projectsTagsLink => 'Etiquetas';

  @override
  String get projectsCancel => 'Cancelar';

  @override
  String get projectsSearchHint => 'Buscar proyectos';

  @override
  String get projectsSearchLabel => 'Buscar proyectos';

  @override
  String get projectsClearSearch => 'Borrar búsqueda';

  @override
  String get projectsFilterStatusLabel => 'Filtrar por estado';

  @override
  String get projectsFilterAll => 'Todos';

  @override
  String get projectsFilterAreaLabel => 'Filtrar por área';

  @override
  String get projectsFilterAllAreas => 'Todas las áreas';

  @override
  String get projectsAreaNone => 'Sin área';

  @override
  String get projectsLayoutLabel => 'Diseño';

  @override
  String get projectsLayoutCards => 'Tarjetas';

  @override
  String get projectsLayoutList => 'Lista';

  @override
  String get projectsStatusActive => 'Activo';

  @override
  String get projectsStatusPaused => 'En pausa';

  @override
  String get projectsStatusCompleted => 'Completado';

  @override
  String get projectsStatusArchived => 'Archivado';

  @override
  String projectsGroupToggle(String name) {
    return 'Mostrar u ocultar $name';
  }

  @override
  String projectsGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count proyectos',
      one: '$count proyecto',
    );
    return '$_temp0';
  }

  @override
  String projectsGroupAddProject(String name) {
    return 'Agregar un proyecto a $name';
  }

  @override
  String get projectsGroupEmpty => 'Aún no hay proyectos en esta área.';

  @override
  String get projectsGroupEmptyFiltered =>
      'Ningún proyecto de aquí coincide con el filtro.';

  @override
  String projectsCountOpen(int count) {
    return '$count abiertas';
  }

  @override
  String projectsCountDone(int count) {
    return '$count hechas';
  }

  @override
  String projectsCountOverdue(int count) {
    return '$count atrasadas';
  }

  @override
  String get projectsCountsNone => 'Aún no hay tareas';

  @override
  String get projectsEmptyTitle => 'Aún no hay proyectos';

  @override
  String get projectsEmptyBody =>
      'Un proyecto es una meta con tareas. Las áreas agrupan proyectos por parte de tu vida, como Trabajo o Casa. Un proyecto también puede no tener área.';

  @override
  String get projectsEmptySetUpAreas => 'Configurar áreas';

  @override
  String get projectsNoResultsTitle => 'Ningún proyecto coincide';

  @override
  String get projectsNoResultsBody =>
      'Prueba con otro estado, área o búsqueda.';

  @override
  String get projectsNoResultsClear => 'Borrar filtros';

  @override
  String projectsMenuLabel(String name) {
    return 'Acciones de $name';
  }

  @override
  String get projectsMenuEdit => 'Editar';

  @override
  String get projectsMenuPause => 'Pausar';

  @override
  String get projectsMenuResume => 'Reanudar';

  @override
  String get projectsMenuComplete => 'Marcar como completado';

  @override
  String get projectsMenuReopen => 'Reabrir';

  @override
  String get projectsMenuArchive => 'Archivar';

  @override
  String get projectsMenuRestore => 'Restaurar';

  @override
  String get projectsMenuMoveToArea => 'Mover a un área';

  @override
  String get projectsMenuDelete => 'Eliminar proyecto';

  @override
  String projectsToastPaused(String name) {
    return '$name en pausa.';
  }

  @override
  String projectsToastResumed(String name) {
    return '$name reanudado.';
  }

  @override
  String projectsToastCompleted(String name) {
    return '$name marcado como completado.';
  }

  @override
  String projectsToastReopened(String name) {
    return '$name reabierto.';
  }

  @override
  String projectsToastArchived(String name) {
    return '$name archivado.';
  }

  @override
  String projectsToastRestored(String name) {
    return '$name restaurado.';
  }

  @override
  String projectsToastMovedNone(String name) {
    return '$name salió de su área.';
  }

  @override
  String projectsToastDeleted(String name) {
    return '$name eliminado.';
  }

  @override
  String projectsToastMoved(String name, String area) {
    return '$name se movió a $area.';
  }

  @override
  String projectsDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get projectsDeleteMessage =>
      'Esto elimina el proyecto y todo lo que contiene. Puedes deshacerlo durante unos minutos.';

  @override
  String get projectsDeleteMessageEmpty =>
      'Este proyecto no tiene tareas. Puedes deshacer la eliminación durante unos minutos.';

  @override
  String get projectsDeleteConfirm => 'Eliminar proyecto';

  @override
  String get projectsDeleteTasks => 'Tareas eliminadas';

  @override
  String get projectsDeleteSubtasks => 'Subtareas eliminadas';

  @override
  String get projectsDeleteOther =>
      'Otros elementos eliminados (recordatorios, reglas de repetición, vínculos de etiquetas)';

  @override
  String get projectsFormTitleNew => 'Nuevo proyecto';

  @override
  String get projectsFormTitleEdit => 'Editar proyecto';

  @override
  String get projectsFormResize => 'Cambiar tamaño del panel';

  @override
  String get projectsFormSave => 'Guardar';

  @override
  String get projectsFormCreate => 'Crear proyecto';

  @override
  String get projectsFieldName => 'Nombre';

  @override
  String get projectsFieldArea => 'Área';

  @override
  String get projectsFieldColour => 'Color';

  @override
  String get projectsFieldIcon => 'Ícono';

  @override
  String get projectsFieldDescription => 'Descripción';

  @override
  String get projectsFieldStatus => 'Estado';

  @override
  String get projectsFieldOptional => 'Opcional';

  @override
  String get projectsErrorNameRequired => 'Ponle un nombre al proyecto.';

  @override
  String projectsErrorNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String get projectsErrorAreaGone =>
      'Esa área se eliminó. Elige otra o ninguna.';

  @override
  String get projectsColourNone => 'Sin definir';

  @override
  String get projectsColourCopper => 'Cobre';

  @override
  String get projectsColourBlue => 'Azul';

  @override
  String get projectsColourGreen => 'Verde';

  @override
  String get projectsColourAmber => 'Ámbar';

  @override
  String get projectsColourPurple => 'Morado';

  @override
  String get projectsColourRed => 'Rojo';

  @override
  String get projectsColourSlate => 'Pizarra';

  @override
  String get projectsColourOlive => 'Oliva';

  @override
  String get projectsColourGrey => 'Gris';

  @override
  String get projectsColourNavy => 'Azul marino';

  @override
  String get projectsIconNone => 'Sin definir';

  @override
  String get projectsIconFolder => 'Carpeta';

  @override
  String get projectsIconTasks => 'Tareas';

  @override
  String get projectsIconCalendar => 'Calendario';

  @override
  String get projectsIconFlag => 'Bandera';

  @override
  String get projectsIconStar => 'Estrella';

  @override
  String get projectsIconLabel => 'Etiqueta';

  @override
  String get projectsIconCategory => 'Categoría';

  @override
  String get projectsIconList => 'Lista';

  @override
  String get projectsIconChecklist => 'Lista de verificación';

  @override
  String get projectsIconNote => 'Nota';

  @override
  String get projectsIconBook => 'Libro';

  @override
  String get projectsIconBolt => 'Rayo';

  @override
  String get projectsIconInsights => 'Gráfico';

  @override
  String get projectsIconRun => 'Correr';

  @override
  String get projectsIconWalk => 'Caminar';

  @override
  String get projectsIconFire => 'Llama';

  @override
  String get projectsIconSavings => 'Ahorros';

  @override
  String get projectsIconWallet => 'Billetera';

  @override
  String get projectsDetailBack => 'Volver a Proyectos';

  @override
  String get projectsDetailEdit => 'Editar proyecto';

  @override
  String get projectsDetailTasksHeading => 'Tareas';

  @override
  String get projectsDetailShowCompleted => 'Mostrar completadas';

  @override
  String get projectsDetailAddHint => 'Agrega una tarea a este proyecto';

  @override
  String get projectsDetailAddLabel => 'Agrega una tarea a este proyecto';

  @override
  String get projectsDetailAddButton => 'Agregar tarea';

  @override
  String get projectsDetailAddFailed => 'No se pudo agregar la tarea.';

  @override
  String get projectsDetailEmptyTitle => 'No hay tareas en este proyecto';

  @override
  String projectsDetailEmptyBody(String name) {
    return 'Agrega la primera tarea arriba. Se guardará en $name.';
  }

  @override
  String get projectsDetailEmptyAction => 'Agregar una tarea';

  @override
  String get projectsDetailAllDoneTitle => 'Todo lo de aquí está hecho';

  @override
  String get projectsDetailAllDoneBody =>
      'Muestra las tareas completadas para volver a verlas.';

  @override
  String projectsDetailCheckbox(String title) {
    return 'Completar $title';
  }

  @override
  String get projectsDueToday => 'Hoy';

  @override
  String get projectsDueTomorrow => 'Mañana';

  @override
  String get projectsStartersTitle => 'Empezar con una plantilla';

  @override
  String get projectsStartersBody =>
      'Un plan listo con hitos y tareas con fecha. Eliges el nombre y la fecha de inicio antes de que se cree nada.';

  @override
  String get projectsStarterUse => 'Usar';

  @override
  String projectsStarterUseLabel(String name) {
    return 'Usar la plantilla $name';
  }

  @override
  String get projectsStartersAll => 'Ver todas las plantillas';

  @override
  String get projectsStartersFromTemplate => 'Empezar con una plantilla';

  @override
  String get areasTitle => 'Áreas';

  @override
  String get areasBack => 'Atrás';

  @override
  String get areasCancel => 'Cancelar';

  @override
  String get areasAdd => 'Agregar área';

  @override
  String get areasIntro =>
      'Las áreas son las partes de tu vida a las que pertenecen los proyectos, como Trabajo o Casa. Un proyecto también puede no tener área.';

  @override
  String get areasEmptyTitle => 'Aún no hay áreas';

  @override
  String get areasEmptyBody =>
      'Un área agrupa proyectos relacionados, por ejemplo Trabajo, Casa o Salud. También puedes tener proyectos sin ninguna área.';

  @override
  String get areasGoToAreas => 'Ir a Áreas';

  @override
  String areasCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count proyectos',
      one: '$count proyecto',
    );
    return '$_temp0';
  }

  @override
  String areasCountOpenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas abiertas',
      one: '$count tarea abierta',
    );
    return '$_temp0';
  }

  @override
  String areasMenuLabel(String name) {
    return 'Acciones de $name';
  }

  @override
  String get areasMenuEdit => 'Editar';

  @override
  String get areasMenuShowProjects => 'Ver en Proyectos';

  @override
  String get areasMenuMoveUp => 'Subir';

  @override
  String get areasMenuMoveDown => 'Bajar';

  @override
  String get areasMenuDelete => 'Eliminar área';

  @override
  String areasMoveUpLabel(String name) {
    return 'Subir $name';
  }

  @override
  String areasMoveDownLabel(String name) {
    return 'Bajar $name';
  }

  @override
  String get areasMoveFirst => 'Ya es la primera.';

  @override
  String get areasMoveLast => 'Ya es la última.';

  @override
  String areasDragHandle(String name) {
    return 'Arrastra para reordenar $name';
  }

  @override
  String get areasFormTitleNew => 'Nueva área';

  @override
  String get areasFormTitleEdit => 'Editar área';

  @override
  String get areasFormCreate => 'Crear área';

  @override
  String get areasFormSave => 'Guardar';

  @override
  String get areasFieldName => 'Nombre';

  @override
  String get areasFieldColour => 'Color';

  @override
  String get areasFieldDescription => 'Descripción';

  @override
  String get areasFieldOptional => 'Opcional';

  @override
  String get areasErrorNameRequired => 'Ponle un nombre al área.';

  @override
  String areasErrorNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String areasDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get areasDeleteMessage =>
      'Primero se sacan sus proyectos y pasan a Sin área. Solo se elimina el área: sus proyectos y sus tareas se conservan.';

  @override
  String get areasDeleteMessageEmpty =>
      'Esta área no tiene proyectos. Solo se elimina el área.';

  @override
  String get areasDeleteConfirm => 'Sacar proyectos y eliminar área';

  @override
  String get areasDeleteConfirmEmpty => 'Eliminar área';

  @override
  String get areasDeleteProjectsKept => 'Proyectos movidos a Sin área';

  @override
  String get areasDeleteTasksKept => 'Tareas abiertas conservadas';

  @override
  String areasToastDeleted(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sus $count proyectos ahora están en Sin área.',
      one: 'Su proyecto ahora está en Sin área.',
    );
    return '$name eliminada. $_temp0';
  }

  @override
  String areasToastDeletedEmpty(String name) {
    return '$name eliminada.';
  }

  @override
  String get areasDetailAddProject => 'Agregar proyecto';

  @override
  String get areasDetailEdit => 'Editar área';

  @override
  String get areasDetailEmptyTitle => 'No hay proyectos en esta área';

  @override
  String get areasDetailEmptyBody =>
      'Agrega un proyecto aquí o mueve uno existente desde su menú.';

  @override
  String get tagsTitle => 'Etiquetas';

  @override
  String get tagsBack => 'Atrás';

  @override
  String get tagsCancel => 'Cancelar';

  @override
  String get tagsAddHint => 'Nombre de la nueva etiqueta';

  @override
  String get tagsAddLabel => 'Nombre de la nueva etiqueta';

  @override
  String get tagsAddButton => 'Agregar etiqueta';

  @override
  String tagsUseExisting(String name) {
    return 'Mejor conservar \"$name\"';
  }

  @override
  String get tagsSearchHint => 'Buscar etiquetas';

  @override
  String get tagsSearchLabel => 'Buscar etiquetas';

  @override
  String get tagsClearSearch => 'Borrar búsqueda';

  @override
  String get tagsSortLabel => 'Ordenar etiquetas';

  @override
  String get tagsSortName => 'Nombre';

  @override
  String get tagsSortUsage => 'Más usadas';

  @override
  String get tagsEmptyTitle => 'Aún no hay etiquetas';

  @override
  String get tagsEmptyBody =>
      'Las etiquetas marcan tareas de distintos proyectos, como mandado o en espera. Agrega una arriba y póntela en cualquier tarea.';

  @override
  String get tagsEmptyAction => 'Agregar una etiqueta';

  @override
  String get tagsNoResultsTitle => 'Ninguna etiqueta coincide';

  @override
  String get tagsNoResultsBody => 'Prueba con otra búsqueda.';

  @override
  String get tagsNoResultsClear => 'Borrar búsqueda';

  @override
  String tagsUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '$count tarea',
    );
    return '$_temp0';
  }

  @override
  String get tagsErrorNameRequired => 'Ponle un nombre a la etiqueta.';

  @override
  String tagsErrorNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String tagsErrorTaken(String name) {
    return 'Ya existe una etiqueta llamada \"$name\".';
  }

  @override
  String tagsErrorSimilar(String name) {
    return 'Es demasiado parecida a la etiqueta existente \"$name\".';
  }

  @override
  String tagsMenuLabel(String name) {
    return 'Acciones de $name';
  }

  @override
  String get tagsMenuRename => 'Renombrar';

  @override
  String get tagsMenuColour => 'Cambiar color';

  @override
  String get tagsMenuShowTasks => 'Mostrar tareas';

  @override
  String get tagsMenuMerge => 'Combinar con otra etiqueta';

  @override
  String get tagsMenuDelete => 'Eliminar etiqueta';

  @override
  String get tagsColourLabel => 'Color de la etiqueta';

  @override
  String tagsRenameLabel(String name) {
    return 'Renombrar $name';
  }

  @override
  String get tagsRenameSave => 'Guardar';

  @override
  String tagsMergeInstead(String name, String existing) {
    return 'Mejor combinar \"$name\" con \"$existing\"';
  }

  @override
  String tagsMergeTitle(String name) {
    return 'Combinar $name';
  }

  @override
  String tagsMergeMessage(String name) {
    return 'Todas las tareas con la etiqueta $name recibirán la que elijas y luego se quitará $name.';
  }

  @override
  String get tagsMergeTargetLabel => 'Conservar esta etiqueta';

  @override
  String get tagsMergeTargetHint => 'Elige una etiqueta';

  @override
  String tagsMergeOption(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '$count tarea',
    );
    return '$name ($_temp0)';
  }

  @override
  String get tagsMergeNoOthers => 'No hay otra etiqueta con la que combinar.';

  @override
  String tagsMergeGain(String name) {
    return 'Tareas que reciben $name';
  }

  @override
  String tagsMergeAlready(String name) {
    return 'Tareas que ya tienen $name';
  }

  @override
  String tagsMergeRemoved(String name) {
    return 'Etiqueta $name eliminada';
  }

  @override
  String get tagsMergeIrreversible => 'Una combinación no se puede deshacer.';

  @override
  String get tagsMergeConfirm => 'Combinar etiquetas';

  @override
  String get tagsMergeNeedTarget => 'Primero elige qué etiqueta conservar.';

  @override
  String get tagsMergeBusy => 'Combinando';

  @override
  String get tagsMergeFailed => 'La combinación falló y no se cambió nada.';

  @override
  String tagsToastMerged(String source, String target, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas recibieron',
      one: '$count tarea recibió',
    );
    return 'Se combinó $source con $target. $_temp0 $target.';
  }

  @override
  String tagsDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get tagsDeleteMessage =>
      'La etiqueta se quita de todas las tareas. Las tareas se conservan.';

  @override
  String get tagsDeleteConfirm => 'Eliminar etiqueta';

  @override
  String get tagsDeleteTasks => 'Tareas que pierden esta etiqueta';

  @override
  String tagsToastDeleted(String name) {
    return '$name eliminada.';
  }

  @override
  String get rruleFormTitle => 'Repetir';

  @override
  String get rruleFormTitleNew => 'Nueva tarea repetitiva';

  @override
  String get rruleFormResize => 'Cambiar tamaño del panel';

  @override
  String get rruleLoadFailed => 'No se pudo cargar la repetición.';

  @override
  String get rruleFieldTitle => 'Tarea';

  @override
  String get rruleTitleHint => 'Qué se repite, por ejemplo Regar las plantas';

  @override
  String get rruleFieldFrequency => 'Se repite';

  @override
  String get rruleFreqDaily => 'Cada día';

  @override
  String get rruleFreqWeekdays => 'Cada día laborable';

  @override
  String get rruleFreqWeekly => 'Cada semana';

  @override
  String get rruleFreqBiweekly => 'Cada 2 semanas';

  @override
  String get rruleFreqMonthly => 'Cada mes';

  @override
  String get rruleFreqLastDay => 'Último día del mes';

  @override
  String get rruleFreqCustom => 'Cada N días';

  @override
  String get rruleFieldInterval => 'Repetir cada';

  @override
  String get rruleIntervalUnit => 'días';

  @override
  String get rruleIntervalHelp =>
      'Días completos entre una repetición y la siguiente.';

  @override
  String get rruleFieldStart => 'Primera fecha';

  @override
  String get rruleDateHint => 'Elige una fecha';

  @override
  String get rruleFieldEnd => 'Termina';

  @override
  String get rruleEndNever => 'Nunca';

  @override
  String get rruleEndOnDate => 'En una fecha';

  @override
  String get rruleEndAfter => 'Tras un número de veces';

  @override
  String get rruleFieldEndDate => 'Última fecha';

  @override
  String get rruleFieldCount => 'Número de repeticiones';

  @override
  String get rruleCountUnit => 'veces';

  @override
  String get rruleFieldPriority => 'Prioridad';

  @override
  String get rruleActiveLabel => 'Activa';

  @override
  String get rruleActiveOn => 'Las nuevas repeticiones aparecen en tus listas.';

  @override
  String get rruleActiveOff =>
      'En pausa: no aparece ninguna repetición hasta que la vuelvas a activar.';

  @override
  String get rruleCancel => 'Cancelar';

  @override
  String get rruleCreate => 'Crear';

  @override
  String get rruleSave => 'Guardar';

  @override
  String get rruleDeleteButton => 'Eliminar tarea y serie';

  @override
  String get rruleErrTitle => 'Ponle un nombre a la tarea.';

  @override
  String get rruleErrInterval => 'Escribe un número entero de días, 1 o más.';

  @override
  String rruleErrIntervalLarge(int max) {
    return 'Usa $max días o menos.';
  }

  @override
  String get rruleErrEndDateMissing => 'Elige la última fecha.';

  @override
  String get rruleErrEndBeforeStart =>
      'La última fecha no puede ser anterior a la primera.';

  @override
  String get rruleErrCount => 'Escribe un número entero de veces, 1 o más.';

  @override
  String rruleErrCountLarge(int max) {
    return 'Usa $max veces o menos.';
  }

  @override
  String get rruleBannerExists =>
      'Esta tarea ya se repite. Cierra esto y ábrela de nuevo para editar la repetición existente.';

  @override
  String get rruleBannerGone =>
      'Esta repetición se eliminó en otro lugar, así que no se guardó nada.';

  @override
  String get rruleBannerTaskGone => 'Esta tarea ya no existe.';

  @override
  String get rrulePreviewTitle => 'Vista previa';

  @override
  String get rrulePreviewToggle => 'Mostrar u ocultar la vista previa';

  @override
  String get rrulePreviewInvalid =>
      'Corrige los campos marcados para ver cuándo se repite.';

  @override
  String rruleSentence(String description) {
    return 'Se repetirá: $description.';
  }

  @override
  String get rruleNextDates => 'Próximas fechas';

  @override
  String get rruleNoDates =>
      'No hay fechas a partir de hoy: la repetición ya terminó.';

  @override
  String get rruleInToday => 'Hoy';

  @override
  String get rruleInTomorrow => 'Mañana';

  @override
  String rruleInDays(int count) {
    return 'En $count días';
  }

  @override
  String rruleDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $count días',
      one: 'Hace $count día',
    );
    return '$_temp0';
  }

  @override
  String rruleDateClamped(String date) {
    return '$date (último día)';
  }

  @override
  String rruleNoteShortMonth(int day) {
    return 'Los meses con menos de $day días usan su último día.';
  }

  @override
  String rruleNoteShortMonthExample(int day, String date) {
    return 'Los meses con menos de $day días usan su último día, por ejemplo $date.';
  }

  @override
  String get rruleNoteLastDay =>
      'Cada repetición cae en el último día de su mes, sin importar cuántos días tenga.';

  @override
  String rruleNoteWeekdayLater(String date) {
    return 'La primera fecha es fin de semana, así que la primera repetición es el $date.';
  }

  @override
  String get rruleNoteAlreadyEnded =>
      'Esta repetición termina antes de hoy, así que no aparecerá en tus listas.';

  @override
  String get rruleNoteNeverEnds =>
      'No tiene fin, así que continúa hasta que la pauses o la elimines.';

  @override
  String get rruleEveryDay => 'Cada día';

  @override
  String get rruleEveryWeekday => 'Cada día laborable';

  @override
  String get rruleEveryWeek => 'Cada semana';

  @override
  String get rruleEveryTwoWeeks => 'Cada 2 semanas';

  @override
  String rruleMonthlyOnDay(int day) {
    return 'Cada mes el día $day';
  }

  @override
  String get rruleLastDay => 'Último día de cada mes';

  @override
  String rruleEveryNDays(int count) {
    return 'Cada $count días';
  }

  @override
  String rruleDescribeUntil(String summary, String date) {
    return '$summary, hasta el $date';
  }

  @override
  String rruleDescribeCount(String summary, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count veces',
      one: 'una vez',
    );
    return '$summary, $_temp0';
  }

  @override
  String rruleDeleteTitle(String title) {
    return '¿Eliminar $title?';
  }

  @override
  String get rruleDeleteMessage =>
      'Se eliminan la tarea repetitiva y su repetición, y con ellas todas las repeticiones que completaste, omitiste o cambiaste. Las repeticiones no son tareas propias, así que no queda nada como historial. Puedes deshacerlo durante unos minutos.';

  @override
  String get rruleDeleteConfirm => 'Eliminar';

  @override
  String get rruleDeleteSeries => 'Tarea repetitiva';

  @override
  String get rruleDeleteRules => 'Reglas de repetición';

  @override
  String get rruleDeleteChanged =>
      'Repeticiones completadas, omitidas o cambiadas';

  @override
  String get rruleDeleteReminders => 'Recordatorios';

  @override
  String get rruleDeleteSubtasks => 'Subtareas';

  @override
  String rruleToastDeleted(String title) {
    return '$title eliminada.';
  }

  @override
  String rruleToastPaused(String title) {
    return '$title en pausa.';
  }

  @override
  String rruleToastResumed(String title) {
    return '$title reanudada.';
  }

  @override
  String get rruleListNew => 'Nueva tarea repetitiva';

  @override
  String get rruleListEmptyTitle => 'Aún no se repite nada';

  @override
  String get rruleListEmpty =>
      'Una tarea repetitiva vuelve sola: Pagar la renta cada mes el día 1, o Regar las plantas cada lunes. Cada vez que aparece, puedes completarla, omitirla o moverla sin cambiar el resto.';

  @override
  String rruleListNext(String date) {
    return 'Próxima: $date';
  }

  @override
  String get rruleListNoNext => 'Sin próxima fecha';

  @override
  String rruleListMovedFrom(String date) {
    return 'Movida desde el $date';
  }

  @override
  String get rruleListPaused => 'En pausa';

  @override
  String get rruleListEnded => 'Terminada';

  @override
  String rruleListChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repeticiones cambiadas',
      one: '$count repetición cambiada',
    );
    return '$_temp0';
  }

  @override
  String rruleListEditLabel(String title) {
    return 'Editar la repetición de $title';
  }

  @override
  String rruleListActionsLabel(String title) {
    return 'Acciones de $title';
  }

  @override
  String get rruleMenuEdit => 'Editar repetición';

  @override
  String get rruleMenuPause => 'Pausar';

  @override
  String get rruleMenuResume => 'Reanudar';

  @override
  String get rruleMenuDelete => 'Eliminar tarea y serie';

  @override
  String get occSectionTitle => 'Repetitivas';

  @override
  String occCompleteLabel(String title) {
    return 'Completar $title para este día';
  }

  @override
  String occMenuLabel(String title) {
    return 'Acciones de $title';
  }

  @override
  String occTagMoved(String date) {
    return 'Movida desde el $date';
  }

  @override
  String get occTagChanged => 'Cambiada';

  @override
  String get occActionComplete => 'Completar esta';

  @override
  String get occActionSkip => 'Omitir esta';

  @override
  String get occActionMove => 'Mover a otro día';

  @override
  String get occActionPriority => 'Prioridad de esta';

  @override
  String get occActionEdit => 'Editar esta';

  @override
  String get occActionClear => 'Volver a la repetición';

  @override
  String get occActionEditRepeat => 'Editar repetición';

  @override
  String get occActionMore => 'Más';

  @override
  String occToastCompleted(String title) {
    return '$title completada para este día.';
  }

  @override
  String occToastSkipped(String title) {
    return '$title omitida para este día.';
  }

  @override
  String occToastMoved(String title, String date) {
    return '$title movida al $date.';
  }

  @override
  String occToastPriority(String title) {
    return 'Se cambió la prioridad de $title para este día.';
  }

  @override
  String occToastEdited(String title) {
    return 'Se cambió $title para este día.';
  }

  @override
  String occToastCleared(String title) {
    return '$title volvió a la repetición.';
  }

  @override
  String occToastSkippedOlder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se omitieron $count repeticiones anteriores.',
      one: 'Se omitió $count repetición anterior.',
    );
    return '$_temp0';
  }

  @override
  String get occRuleGone =>
      'Esta tarea repetitiva se eliminó, así que no cambió nada.';

  @override
  String occOlderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repeticiones anteriores están atrasadas',
      one: '$count repetición anterior está atrasada',
    );
    return '$_temp0';
  }

  @override
  String occOlderBody(int days) {
    return 'Tienen más de $days días, por eso no aparecen en la lista.';
  }

  @override
  String get occOlderSkip => 'Omitirlas todas';

  @override
  String occSheetTitle(String title) {
    return '$title';
  }

  @override
  String occSheetScheduled(String date) {
    return 'Programada para el $date';
  }

  @override
  String get occSheetDate => 'Día';

  @override
  String get occSheetPriority => 'Prioridad';

  @override
  String get occSheetNotes => 'Nota';

  @override
  String get occSheetOptional => 'Opcional';

  @override
  String get occSheetHelp =>
      'Estos cambios se aplican solo a este día. La tarea repetitiva y sus otros días se quedan como están.';

  @override
  String get occSheetClear => 'Restablecer';

  @override
  String get occSheetCancel => 'Cancelar';

  @override
  String get occSheetSave => 'Guardar';

  @override
  String get occOlderShowAll => 'Mostrar cada una';

  @override
  String get occOlderHide => 'Ocultarlas';

  @override
  String get occRulePaused =>
      'Esta tarea repetitiva está en pausa, así que no cambió nada.';

  @override
  String get rstopMenu => 'Dejar de repetir y conservar la tarea';

  @override
  String get rstopHelp =>
      'La tarea se queda, con sus notas, subtareas y etiquetas. Solo se quitan la repetición y los cambios de días sueltos.';

  @override
  String rstopTitle(String title) {
    return '¿Dejar de repetir $title?';
  }

  @override
  String rstopMessage(String title) {
    return '$title vuelve a ser una tarea normal y aparece en tus listas de tareas. Sus notas, subtareas y etiquetas se conservan. Puedes deshacerlo durante unos minutos.';
  }

  @override
  String get rstopConfirm => 'Dejar de repetir';

  @override
  String get rstopRule => 'Regla de repetición';

  @override
  String get rstopChanged =>
      'Días completados, omitidos o cambiados que se quitarán';

  @override
  String rstopToast(String title) {
    return '$title ya no se repite.';
  }

  @override
  String get rstopNotice =>
      'Esta tarea se repetirá. Pasa a la lista de Repetitivas y aparece como repeticiones. Sus notas, subtareas y etiquetas se quedan en la tarea.';

  @override
  String get rstopOpenTask => 'Abrir tarea';

  @override
  String get inboxTitle => 'Bandeja de entrada';

  @override
  String inboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '$count elemento',
    );
    return '$_temp0';
  }

  @override
  String get inboxSearchHint => 'Buscar en la bandeja';

  @override
  String get inboxSearchLabel => 'Buscar en la bandeja de entrada';

  @override
  String get inboxSearchClear => 'Borrar búsqueda';

  @override
  String get inboxSortLabel => 'Ordenar por hora de captura';

  @override
  String get inboxSortNewest => 'Más recientes primero';

  @override
  String get inboxSortOldest => 'Más antiguas primero';

  @override
  String get inboxAddHint => 'Agregar a la bandeja';

  @override
  String get inboxZeroTitle => 'Bandeja vacía';

  @override
  String get inboxZero =>
      'Todo lo que capturaste tiene su lugar. No hay nada esperando para clasificar.';

  @override
  String get inboxFirstTitle => 'Aún no hay nada capturado';

  @override
  String get inboxFirst =>
      'Todo lo que agregues sin fecha ni proyecto llega aquí, para que lo ordenes después.';

  @override
  String get inboxFirstAction => 'Capturar una tarea';

  @override
  String get inboxNoResultsTitle => 'Sin coincidencias';

  @override
  String get inboxNoResults =>
      'Ninguna tarea de la bandeja coincide con esa búsqueda.';

  @override
  String inboxNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La búsqueda oculta $count tareas.',
      one: 'La búsqueda oculta $count tarea.',
    );
    return '$_temp0';
  }

  @override
  String get inboxTriageTitle => 'Clasificar esta tarea';

  @override
  String get inboxTriageIdle => 'Elige una tarea para clasificarla.';

  @override
  String inboxCapturedToday(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Capturada hoy a las $timeString';
  }

  @override
  String inboxCapturedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Capturada el $dateString';
  }

  @override
  String get inboxFieldProject => 'Proyecto';

  @override
  String get inboxFieldDue => 'Vencimiento';

  @override
  String get inboxFieldPriority => 'Prioridad';

  @override
  String get inboxFieldTags => 'Etiquetas';

  @override
  String get inboxAssignProject => 'Asignar proyecto';

  @override
  String get inboxDueToday => 'Hoy';

  @override
  String get inboxDueTomorrow => 'Mañana';

  @override
  String get inboxDuePick => 'Elegir fecha';

  @override
  String get inboxDueClear => 'Quitar fecha';

  @override
  String get inboxTag => 'Agregar etiqueta';

  @override
  String get inboxSomeday => 'Mover a Algún día';

  @override
  String get inboxComplete => 'Completar';

  @override
  String get inboxOpen => 'Abrir detalles';

  @override
  String get inboxDelete => 'Eliminar';

  @override
  String get inboxKeysHint =>
      'Teclas: T hoy, M mañana, D elegir fecha, P proyecto, 1 a 5 prioridad, S Algún día, C completar, J y K mover.';

  @override
  String get taskdetailBreadcrumb => 'Tareas';

  @override
  String taskdetailBreadcrumbIn(String project) {
    return 'Tareas / $project';
  }

  @override
  String get taskdetailBack => 'Volver a las tareas';

  @override
  String get taskdetailClose => 'Cerrar tarea';

  @override
  String get taskdetailEdit => 'Editar';

  @override
  String get taskdetailMore => 'Más acciones';

  @override
  String get taskdetailDuplicate => 'Duplicar tarea';

  @override
  String get taskdetailDelete => 'Eliminar tarea';

  @override
  String get taskdetailTitleHint => 'Título de la tarea';

  @override
  String get taskdetailFlags => 'Opciones';

  @override
  String taskdetailDueAt(String date, String time) {
    return '$date a las $time';
  }

  @override
  String get taskdetailNoReminders =>
      'No hay recordatorios. Usa Editar para agregar uno.';

  @override
  String taskdetailReminderAt(String date, String time) {
    return '$date a las $time';
  }

  @override
  String taskdetailTagRemove(String name) {
    return 'Quitar etiqueta $name';
  }

  @override
  String get taskdetailSaveFailed =>
      'No se pudo guardar ese cambio. Se restauró lo anterior.';

  @override
  String get taskdetailNotesSaved => 'Guardado';

  @override
  String get taskdetailNotesUnsaved => 'Cambios sin guardar';

  @override
  String get taskdetailNotesSaving => 'Guardando';

  @override
  String get taskdetailNotesFailed => 'No se pudieron guardar las notas';

  @override
  String get taskdetailChangedElsewhere =>
      'Esta tarea se cambió en otro lugar. Estás viendo la última versión.';

  @override
  String get taskdetailConflictTitle =>
      'Esta tarea cambió mientras la editabas';

  @override
  String get taskdetailConflictMessage =>
      'Tu texto sin guardar no se ha guardado sobre la nueva versión. Conserva tus ediciones para guardarlas encima, o carga la última versión y descártalas.';

  @override
  String get taskdetailConflictKeep => 'Conservar mis ediciones';

  @override
  String get taskdetailConflictLatest => 'Cargar la última';

  @override
  String get taskdetailUnsavedTitle => 'No se pudieron guardar tus notas';

  @override
  String get taskdetailUnsavedMessage =>
      'Descarta el texto sin guardar, o sigue editando e inténtalo de nuevo.';

  @override
  String get taskdetailActivity => 'Actividad';

  @override
  String taskdetailCreated(String when) {
    return 'Creada $when';
  }

  @override
  String taskdetailEdited(String when) {
    return 'Editada $when';
  }

  @override
  String taskdetailCompleted(String when) {
    return 'Completada $when';
  }

  @override
  String get taskdetailSubtasks => 'Subtareas';

  @override
  String taskdetailSubtaskProgress(int done, int total) {
    return '$done de $total hechas';
  }

  @override
  String get taskdetailSubtasksError => 'No se pudieron cargar las subtareas.';

  @override
  String get taskdetailSubtaskHint => 'Agrega una subtarea';

  @override
  String get taskdetailSubtaskAddLabel => 'Título de la nueva subtarea';

  @override
  String get taskdetailSubtaskAdd => 'Agregar';

  @override
  String get taskdetailSubtaskTitleLabel => 'Título de la subtarea';

  @override
  String taskdetailSubtaskComplete(String title) {
    return 'Completar $title';
  }

  @override
  String taskdetailSubtaskReopen(String title) {
    return 'Reabrir $title';
  }

  @override
  String taskdetailSubtaskMore(String title) {
    return 'Acciones de $title';
  }

  @override
  String get taskdetailSubtaskMenu => 'Acciones de la subtarea';

  @override
  String get taskdetailSubtaskUp => 'Subir';

  @override
  String get taskdetailSubtaskDown => 'Bajar';

  @override
  String get taskdetailSubtaskMoveEdge => 'Ya está al final de la lista.';

  @override
  String get taskdetailSubtaskDelete => 'Eliminar subtarea';

  @override
  String get taskdetailSubtaskFailed =>
      'No se pudo guardar el cambio de la subtarea.';

  @override
  String get taskdetailResize => 'Cambiar tamaño del panel de la tarea';

  @override
  String get taskdetailDraftToast => 'Notas sin guardar, toca para restaurar';

  @override
  String get taskdetailDraftConflictToast =>
      'La tarea cambió en otro lugar, así que tu texto no se guardó. Toca para restaurar.';

  @override
  String get taskdetailDraftDeletedToast =>
      'La tarea se eliminó, así que no se pudo guardar tu texto.';

  @override
  String get taskdetailDraftRestore => 'Restaurar';

  @override
  String get taskdetailDraftDiscard => 'Descartar';

  @override
  String get taskdetailDraftCopy => 'Copiar texto';

  @override
  String get taskdetailDraftCopied => 'Copiado';

  @override
  String get taskdetailDraftBanner => 'Tienes texto sin guardar de antes.';

  @override
  String get taskdetailDeletedTitle => 'Esta tarea se eliminó';

  @override
  String get taskdetailDeletedMessage =>
      'No se pudo guardar tu texto porque la tarea se eliminó en otro lugar. Cópialo para conservarlo.';

  @override
  String get notifsBack => 'Volver a Ajustes';

  @override
  String get notifsRemindersTitle => 'Recordatorios';

  @override
  String get notifsRemindersIntro =>
      'Todo lo programado para avisarte, en tu hora local.';

  @override
  String get notifsSettingsTitle => 'Ajustes de notificaciones';

  @override
  String get notifsSettingsIntro =>
      'Los recordatorios se programan en este dispositivo. Llegan aunque TaskFlow esté cerrado.';

  @override
  String get notifsSectionTitle => 'Notificaciones';

  @override
  String get notifsRowSettingsTitle => 'Ajustes de notificaciones';

  @override
  String get notifsRowSettingsBody =>
      'Permiso, horas de silencio y hora predeterminada del recordatorio';

  @override
  String get notifsRowRemindersTitle => 'Recordatorios';

  @override
  String get notifsRowRemindersBody => 'Todo lo programado para avisarte';

  @override
  String get notifsLoading => 'Cargando recordatorios';

  @override
  String get notifsLoadError => 'No se pudieron cargar los recordatorios.';

  @override
  String get notifsEmptyTitle => 'No hay recordatorios programados';

  @override
  String get notifsEmptyBody =>
      'Agrega un recordatorio a una tarea y aparecerá aquí.';

  @override
  String get notifsSourceTask => 'Tarea';

  @override
  String get notifsRepeatOnce => 'Una vez';

  @override
  String get notifsRepeatRepeating => 'Tarea repetitiva';

  @override
  String get notifsRepeatSnoozed => 'Pospuesto';

  @override
  String notifsFireAt(DateTime date, String time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString a las $time';
  }

  @override
  String get notifsStatusScheduled => 'Programado';

  @override
  String get notifsStatusFailed => 'No registrado';

  @override
  String get notifsErrPermissionDenied =>
      'Las notificaciones no están permitidas, así que no se le dio este recordatorio al sistema.';

  @override
  String get notifsErrPastTime => 'La hora ya había pasado.';

  @override
  String get notifsErrInvalidId =>
      'El sistema rechazó el identificador de este recordatorio.';

  @override
  String get notifsErrIdCollision =>
      'Otro recordatorio usa el mismo identificador del sistema.';

  @override
  String get notifsErrPlatform => 'El sistema no aceptó este recordatorio.';

  @override
  String get notifsErrCancelFailed =>
      'El sistema no pudo cancelar este recordatorio.';

  @override
  String get notifsRetry => 'Intentar de nuevo';

  @override
  String get notifsChangeTime => 'Cambiar hora';

  @override
  String get notifsCancelReminder => 'Cancelar recordatorio';

  @override
  String get notifsCancelAll => 'Cancelar todos';

  @override
  String get notifsTest => 'Enviar una notificación de prueba';

  @override
  String get notifsTestTitle => 'Prueba de TaskFlow';

  @override
  String get notifsTestBody =>
      'Si puedes leer esto, los recordatorios te llegan.';

  @override
  String get notifsTestSent =>
      'En unos segundos llegará una notificación de prueba.';

  @override
  String get notifsTestFailed =>
      'No se pudo programar la notificación de prueba. Mira los problemas de arriba.';

  @override
  String get notifsCancelTitle => '¿Cancelar este recordatorio?';

  @override
  String notifsCancelMessage(String title) {
    return '$title no te avisará a esta hora. La tarea se queda.';
  }

  @override
  String notifsCancelMessageRepeating(String title) {
    return 'Solo se cancela el recordatorio de este día. Los otros días de $title te seguirán avisando.';
  }

  @override
  String get notifsCancelConfirm => 'Cancelar recordatorio';

  @override
  String get notifsKeep => 'Conservarlo';

  @override
  String get notifsCancelAllTitle => '¿Cancelar todos los recordatorios?';

  @override
  String notifsCancelAllMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esto cancela los $count recordatorios que aparecen aquí.',
      one: 'Esto cancela el recordatorio que aparece aquí.',
    );
    return '$_temp0 Tus tareas se quedan.';
  }

  @override
  String get notifsCancelAllConfirm => 'Cancelar todos';

  @override
  String get notifsCancelledToast => 'Recordatorio cancelado.';

  @override
  String get notifsCancelledAllToast => 'Todos los recordatorios cancelados.';

  @override
  String get notifsPermDeniedTitle => 'Las notificaciones están desactivadas';

  @override
  String get notifsPermDeniedAndroid =>
      'Android está bloqueando las notificaciones de TaskFlow, así que los recordatorios no pueden aparecer. Permítelas para volver a recibir recordatorios.';

  @override
  String get notifsPermDeniedWindows =>
      'Las notificaciones de Windows están desactivadas para TaskFlow, así que los recordatorios no pueden aparecer. Actívalas en la configuración de Windows.';

  @override
  String get notifsAllow => 'Permitir notificaciones';

  @override
  String get notifsOpenSettings => 'Abrir ajustes del sistema';

  @override
  String get notifsRationaleTitle =>
      '¿Permitir que los recordatorios te avisen?';

  @override
  String get notifsRationaleBody =>
      'TaskFlow le pide permiso a tu sistema para que un recordatorio pueda aparecer a su hora, incluso con la app cerrada. Nada sale de tu dispositivo.';

  @override
  String get notifsRationaleContinue => 'Continuar';

  @override
  String get notifsRationaleCancel => 'Ahora no';

  @override
  String get notifsExactTitle =>
      'Los recordatorios pueden llegar unos minutos tarde';

  @override
  String get notifsExactBody =>
      'Android no ha permitido las alarmas exactas para TaskFlow. Los recordatorios suenan igual, pero no en el minuto exacto.';

  @override
  String get notifsExactAction => 'Permitir alarmas exactas';

  @override
  String notifsFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudieron programar $count recordatorios',
      one: 'No se pudo programar 1 recordatorio',
    );
    return '$_temp0';
  }

  @override
  String get notifsFailedBody =>
      'El sistema no los aceptó. Cada uno de abajo dice por qué.';

  @override
  String get notifsBatteryTitle =>
      'Algunos teléfonos detienen los recordatorios para ahorrar batería';

  @override
  String get notifsBatteryBody =>
      'Si los recordatorios llegan tarde o no llegan, excluye a TaskFlow de la optimización de batería.';

  @override
  String get notifsBatteryAction => 'Abrir ajustes de batería';

  @override
  String get notifsFocusTitle =>
      'La asistencia de concentración puede retener los recordatorios';

  @override
  String get notifsFocusBody =>
      'Mientras esté activo Concentración o No molestar, Windows puede mantener las notificaciones fuera de vista. Esperan en el centro de notificaciones.';

  @override
  String get notifsFocusAction => 'Abrir ajustes de notificaciones';

  @override
  String get notifsManualAndroid =>
      'Abre Ajustes de Android, luego Aplicaciones, TaskFlow, Notificaciones.';

  @override
  String get notifsManualAndroidBattery =>
      'Abre Ajustes de Android, luego Batería, y pon TaskFlow en Sin restricciones.';

  @override
  String get notifsManualWindows =>
      'Abre Configuración de Windows, luego Sistema, Notificaciones, y activa TaskFlow.';

  @override
  String get notifsPermissionHeading => 'Permiso';

  @override
  String get notifsPermAllowed => 'Las notificaciones están permitidas.';

  @override
  String get notifsPermBlocked => 'Las notificaciones están bloqueadas.';

  @override
  String get notifsTypesHeading => 'Sobre qué avisar';

  @override
  String get notifsTypeTask => 'Recordatorios de tareas';

  @override
  String get notifsTypeHabit => 'Recordatorios de hábitos';

  @override
  String get notifsTypeStreak => 'Racha en riesgo';

  @override
  String get notifsTypeTrigger => 'Disparadores programados';

  @override
  String get notifsTypeCelebration => 'Sonidos de celebración';

  @override
  String get notifsArrivesHabits => 'Llega con Hábitos.';

  @override
  String get notifsArrivesAutomations => 'Llega con Automatizaciones.';

  @override
  String get notifsArrivesProgression => 'Llega con Progresión.';

  @override
  String get notifsQuietHeading => 'Horas de silencio';

  @override
  String get notifsQuietToggle =>
      'Retener recordatorios durante las horas de silencio';

  @override
  String get notifsQuietHelp =>
      'Un recordatorio que cae dentro de las horas de silencio llega cuando terminan.';

  @override
  String get notifsQuietFrom => 'Inicio de las horas de silencio';

  @override
  String get notifsQuietTo => 'Fin de las horas de silencio';

  @override
  String get notifsQuietSame => 'El inicio y el fin deben ser horas distintas.';

  @override
  String get notifsDefaultHeading => 'Recordatorio predeterminado';

  @override
  String get notifsDefaultHelp =>
      'Se usa cuando agregas un recordatorio a una tarea con fecha de vencimiento.';

  @override
  String get notifsDefaultLabel => 'Hora predeterminada del recordatorio';

  @override
  String get notifsDefaultAtDue => 'A la hora de vencimiento';

  @override
  String get notifsSeeReminders => 'Ver recordatorios programados';

  @override
  String get notifsEditTitle => 'Cambiar hora del recordatorio';

  @override
  String get notifsEditSave => 'Guardar';

  @override
  String get notifsEditCancel => 'Cancelar';

  @override
  String get notifsEditRemove => 'Quitar recordatorio';

  @override
  String get notifsEditIncomplete => 'Elige una fecha y una hora.';

  @override
  String get notifsEditSavedToast => 'Hora del recordatorio cambiada.';

  @override
  String get notifsEmptyAction => 'Ir a Tareas';

  @override
  String get paletteTitle => 'Búsqueda y comandos';

  @override
  String get paletteScreenTitle => 'Buscar';

  @override
  String get paletteBack => 'Atrás';

  @override
  String get paletteInputHint => 'Busca o escribe un comando';

  @override
  String get paletteInputLabel => 'Buscar tareas, proyectos y comandos';

  @override
  String get paletteClear => 'Borrar búsqueda';

  @override
  String get paletteFilterLabel => 'Filtrar resultados por tipo';

  @override
  String get paletteFilterAll => 'Todo';

  @override
  String get paletteKindTask => 'Tareas';

  @override
  String get paletteKindProject => 'Proyectos';

  @override
  String get paletteKindArea => 'Áreas';

  @override
  String get paletteKindTag => 'Etiquetas';

  @override
  String get paletteKindSetting => 'Ajustes';

  @override
  String get paletteKindCommand => 'Comandos';

  @override
  String get paletteSuggested => 'Comandos sugeridos';

  @override
  String get paletteRecentSearches => 'Búsquedas recientes';

  @override
  String get paletteRecentItems => 'Elementos recientes';

  @override
  String get paletteClearRecents => 'Borrar todo';

  @override
  String get paletteSearching => 'Buscando';

  @override
  String paletteGroupFailed(String group) {
    return 'No se pudo buscar en $group. Los demás resultados siguen aquí.';
  }

  @override
  String paletteNoResults(String query) {
    return 'Nada coincide con \"$query\".';
  }

  @override
  String get paletteNoResultsHint =>
      'Prueba con menos palabras o más cortas, o pon el filtro en Todo.';

  @override
  String paletteCreateTask(String query) {
    return 'Crear tarea \"$query\"';
  }

  @override
  String get paletteShowAll => 'Mostrar más resultados';

  @override
  String get paletteTip =>
      'Usa las flechas arriba y abajo para moverte, Enter para elegir, Tab para filtrar y Esc para cerrar.';

  @override
  String get paletteActionOpen => 'Abrir';

  @override
  String get paletteActionComplete => 'Completar';

  @override
  String paletteCompleted(String title) {
    return '$title completada.';
  }

  @override
  String get paletteCompleteFailed => 'No se pudo completar la tarea.';

  @override
  String paletteTaskAdded(String title) {
    return 'Se agregó \"$title\" a tu bandeja de entrada.';
  }

  @override
  String get paletteTitleTooLong =>
      'Ese título es demasiado largo para una tarea. Acórtalo e inténtalo de nuevo.';

  @override
  String get paletteTaskDone => 'Hecha';

  @override
  String paletteDueOn(String date) {
    return 'Vence el $date';
  }

  @override
  String get paletteCmdCreateTask => 'Crear tarea';

  @override
  String get paletteCmdCreateTaskHint =>
      'Agrega una tarea a tu bandeja de entrada';

  @override
  String get paletteCmdGoToday => 'Ir a Hoy';

  @override
  String get paletteCmdGoInbox => 'Ir a la bandeja de entrada';

  @override
  String get paletteCmdGoTasks => 'Ir a Tareas';

  @override
  String get paletteCmdGoCalendar => 'Ir a Calendario';

  @override
  String get paletteCmdGoProjects => 'Ir a Proyectos';

  @override
  String get paletteCmdGoSettings => 'Ir a Ajustes';

  @override
  String get paletteCmdNavigation => 'Navegación';

  @override
  String get paletteCmdToggleTheme => 'Cambiar tema';

  @override
  String get paletteCmdToggleThemeHint => 'Entre claro y oscuro';

  @override
  String get paletteCmdExport => 'Exportar datos';

  @override
  String get paletteCmdExportHint => 'Haz una copia o exporta tus datos';

  @override
  String get paletteSettingBackupHint =>
      'Copias de seguridad, restauración e importación';

  @override
  String get paletteKindNote => 'Notas';

  @override
  String get paletteCmdGoNotes => 'Ir a Notas';

  @override
  String get paletteCmdGoReading => 'Abrir la lista de lectura';

  @override
  String get paletteCmdGoRoadmap => 'Abrir la hoja de ruta';

  @override
  String get paletteCmdGoDependencies => 'Abrir el grafo de dependencias';

  @override
  String get paletteCmdGoWhiteboard => 'Abrir la pizarra';

  @override
  String get paletteCmdGoKnowledgeGraph => 'Abrir el grafo de conocimiento';

  @override
  String get paletteCmdGoTemplates => 'Abrir plantillas';

  @override
  String get syncSectionTitle => 'Sincronización';

  @override
  String get syncRowTitle => 'Sincronizar entre dispositivos';

  @override
  String get syncRowBodyOff =>
      'Mantén tus tareas iguales en tu PC y en tu teléfono';

  @override
  String get syncRowBodyOn => 'Activada';

  @override
  String get syncBack => 'Volver a Ajustes';

  @override
  String get syncTitle => 'Sincronización';

  @override
  String get syncLoadFailed =>
      'No se pudieron cargar los ajustes de sincronización.';

  @override
  String get syncSetupIntro =>
      'La sincronización mantiene tus tareas iguales en todos tus dispositivos, sin cuenta ni servidor. Tus datos van solo entre tus propios dispositivos y se cifran con un código de emparejamiento que solo tú tienes.';

  @override
  String get syncSetupNameLabel => 'Nombre de este dispositivo';

  @override
  String get syncSetupNameHint => 'Por ejemplo, PC del escritorio';

  @override
  String get syncSetupHowTitle => '¿Cómo quieres conectar tus dispositivos?';

  @override
  String get syncSetupLanTitle => 'Misma red Wi-Fi';

  @override
  String get syncSetupLanBody =>
      'Los dispositivos de la misma red se encuentran entre sí. Ambos deben tener TaskFlow abierto para sincronizar.';

  @override
  String get syncSetupFolderTitle => 'Carpeta compartida';

  @override
  String get syncSetupFolderBody =>
      'Usa una carpeta que otra herramienta mantenga idéntica en tus PC, como Syncthing u OneDrive.';

  @override
  String get syncSetupFolderAndroid =>
      'No disponible en Android. Usa la misma red Wi-Fi en tu teléfono.';

  @override
  String get syncSetupFolderPick => 'Elegir carpeta';

  @override
  String get syncSetupFolderDialog =>
      'Elige la carpeta compartida de sincronización';

  @override
  String get syncSetupFolderNone => 'Aún no has elegido una carpeta.';

  @override
  String syncSetupFolderPicked(String path) {
    return 'Carpeta: $path';
  }

  @override
  String get syncSetupCodeTitle => 'Código de emparejamiento';

  @override
  String get syncSetupNewTitle => 'Iniciar un grupo nuevo';

  @override
  String get syncSetupNewBody =>
      'Este es el primer dispositivo. Genera un código que escribirás en los demás.';

  @override
  String get syncSetupJoinTitle => 'Unirse con un código';

  @override
  String get syncSetupJoinBody =>
      'Otro dispositivo ya muestra un código. Escríbelo aquí.';

  @override
  String get syncSetupWarnCode =>
      'Mantén este código en privado. Quien lo tenga puede leer tus datos sincronizados. Puedes volver a mostrarlo más tarde en Sincronización.';

  @override
  String get syncSetupCodeLabel => 'Código de tu otro dispositivo';

  @override
  String get syncSetupCodeHint => 'Letras y dígitos, por ejemplo 0G4W2-...';

  @override
  String get syncSetupNeedFolder => 'Primero elige una carpeta.';

  @override
  String get syncSetupNeedCode =>
      'Primero escribe el código de tu otro dispositivo.';

  @override
  String get syncSetupGo => 'Activar sincronización';

  @override
  String get syncCodeInvalid =>
      'Ese código no es válido. Tiene 26 letras y dígitos; los guiones y los espacios no importan.';

  @override
  String get syncCodeCopy => 'Copiar';

  @override
  String get syncCodePaste => 'Pegar';

  @override
  String get syncCodeCopied => 'Código copiado.';

  @override
  String get syncStatusIdle => 'Listo para sincronizar.';

  @override
  String get syncStatusRunning => 'Sincronizando...';

  @override
  String get syncStatusUpToDate => 'Al día.';

  @override
  String get syncStatusPartial =>
      'Sincronizado, pero algunos dispositivos no respondieron';

  @override
  String syncStatusPartialBody(String devices) {
    return 'No responden: $devices. Se volverá a intentar.';
  }

  @override
  String get syncStatusUnreachable =>
      'No se puede llegar a tus otros dispositivos';

  @override
  String get syncStatusUnreachableLan =>
      'Asegúrate de que los otros dispositivos estén encendidos, con TaskFlow abierto y en la misma red Wi-Fi. No se pierde nada; los cambios esperan hasta que se puedan enviar.';

  @override
  String get syncStatusUnreachableFolder =>
      'Asegúrate de que la carpeta esté disponible y de que la herramienta que la sincroniza esté en marcha. No se pierde nada; los cambios esperan hasta que se puedan enviar.';

  @override
  String get syncStatusUpdate =>
      'Actualiza TaskFlow en este dispositivo para sincronizar';

  @override
  String get syncStatusUpdateBody =>
      'Otro dispositivo tiene una versión más nueva. No se pierde nada; este dispositivo espera hasta que se actualice.';

  @override
  String get syncStatusCatchingUp =>
      'Poniéndose al día con tus otros dispositivos';

  @override
  String get syncStatusCatchingUpBody =>
      'Este dispositivo estuvo ausente mucho tiempo. Está leyendo una copia nueva antes de enviar nada, para que los elementos eliminados no puedan volver.';

  @override
  String get syncStatusFailed => 'La sincronización no funcionó';

  @override
  String get syncStatusFailedBody =>
      'Prueba Sincronizar ahora otra vez. Si sigue fallando, copia los datos de comparación de abajo e infórmalo.';

  @override
  String get syncNeverSynced => 'Aún no se ha sincronizado.';

  @override
  String syncLastSync(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Última sincronización el $dateString a las $timeString.';
  }

  @override
  String get syncNow => 'Sincronizar ahora';

  @override
  String get syncNowRunning => 'La sincronización ya está en curso.';

  @override
  String get syncClockTitle => 'Problema con el reloj';

  @override
  String get syncClockBody =>
      'Los cambios de un dispositivo cuyo reloj está más de un día adelantado se retienen, para que un reloj incorrecto no afecte a los demás. Corrige la fecha y la hora en ese dispositivo y pulsa Sincronizar ahora. No se pierde nada mientras espera.';

  @override
  String get syncDevicesTitle => 'Dispositivos';

  @override
  String get syncThisDevice => 'Este dispositivo';

  @override
  String get syncNameSave => 'Guardar nombre';

  @override
  String get syncDeviceNone =>
      'Aún no hay otro dispositivo. Configura la sincronización en tu otro dispositivo con el mismo código de emparejamiento.';

  @override
  String syncDeviceSeen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Visto por última vez el $dateString a las $timeString';
  }

  @override
  String get syncDeviceStale =>
      'No se ve desde hace mucho tiempo. Olvídalo si ya no lo usas.';

  @override
  String get syncDeviceNewer =>
      'Tiene una versión más nueva que este dispositivo.';

  @override
  String get syncDeviceOlder =>
      'Tiene una versión más antigua. Necesita una actualización.';

  @override
  String get syncDeviceForget => 'Olvidar';

  @override
  String syncForgetTitle(String name) {
    return '¿Olvidar $name?';
  }

  @override
  String get syncForgetBody =>
      'Los demás dispositivos dejan de esperarlo antes de limpiar eliminaciones antiguas. Si vuelve después de mucho tiempo, primero se pondrá al día desde una copia nueva. No se elimina nada de este dispositivo.';

  @override
  String get syncPlatformWindows => 'PC con Windows';

  @override
  String get syncPlatformAndroid => 'Teléfono Android';

  @override
  String get syncPlatformOther => 'Dispositivo';

  @override
  String get syncNearbyTitle => 'Encontrados en esta red';

  @override
  String get syncNearbyNone =>
      'Aún no se encontró ningún dispositivo. Abre TaskFlow en el otro dispositivo y espera unos segundos.';

  @override
  String get syncAddressTitle => 'Agregar un dispositivo por dirección';

  @override
  String get syncAddressBody =>
      'Algunas redes Wi-Fi impiden que los dispositivos se encuentren. Escribe la dirección que muestra el otro dispositivo.';

  @override
  String syncMyAddresses(String addresses) {
    return 'Se puede llegar a este dispositivo en: $addresses';
  }

  @override
  String get syncAddressLabel => 'Dirección';

  @override
  String get syncAddressHint => '192.168.1.20:47601';

  @override
  String get syncAddressAdd => 'Agregar';

  @override
  String get syncAddressRemove => 'Quitar';

  @override
  String get syncAddressInvalid =>
      'Eso no es una dirección como 192.168.1.20:47601.';

  @override
  String get syncCodeTitle => 'Código de emparejamiento';

  @override
  String get syncCodeBody =>
      'Escribe este código en tus otros dispositivos. Quien lo tenga puede leer tus datos sincronizados.';

  @override
  String get syncCodeHidden => '*****-*****-*****-*****-*****-*';

  @override
  String get syncCodeShow => 'Mostrar';

  @override
  String get syncCodeHide => 'Ocultar';

  @override
  String get syncHealthTitle => 'Estado';

  @override
  String get syncHealthNothingWaiting => 'No hay nada esperando para enviarse.';

  @override
  String syncHealthWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios esperando para enviarse.',
      one: '$count cambio esperando para enviarse.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos eliminados conservados por seguridad.',
      one: '$count elemento eliminado conservado por seguridad.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthHeldBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios de otros dispositivos retenidos.',
      one: '$count cambio de otro dispositivo retenido.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count versiones reemplazadas de notas conservadas.',
      one: '$count versión reemplazada de una nota conservada.',
    );
    return '$_temp0';
  }

  @override
  String get syncHealthDailyNone => 'Aún no hay verificación diaria.';

  @override
  String syncHealthDailyMatch(int matched, int total) {
    return 'Última verificación diaria: $matched de $total dispositivos muestran los mismos datos.';
  }

  @override
  String syncHealthDailyDiffer(int differing, int total) {
    return 'Última verificación diaria: $differing de $total dispositivos mostraron datos distintos. Puede ser un retraso; vuelve a mirar después de la próxima sincronización.';
  }

  @override
  String get syncCompareCopy => 'Copiar datos de comparación';

  @override
  String get syncCompareCopied => 'Datos de comparación copiados.';

  @override
  String get syncAttnTitle => 'Requiere atención';

  @override
  String get syncAttnNone => 'Nada requiere tu atención.';

  @override
  String syncAttnRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudieron abrir $count archivos de otros dispositivos.',
      one: 'No se pudo abrir $count archivo de otro dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnRejectedWhy =>
      'Normalmente el código de emparejamiento es distinto entre los dispositivos. Comprueba que todos usen el mismo código. No se cambió ni se eliminó nada.';

  @override
  String syncAttnIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos aún se estaban copiando.',
      one: '$count archivo aún se estaba copiando.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnIncompleteWhy =>
      'La herramienta que sincroniza la carpeta no había terminado. Se vuelve a leer en la próxima sincronización.';

  @override
  String syncAttnHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos conservados por ser de otra versión.',
      one: '$count archivo conservado por ser de otra versión.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnHeldWhy =>
      'Otro dispositivo tiene una versión distinta de TaskFlow. Los cambios se conservan y se aplican cuando ambos estén en la misma versión.';

  @override
  String syncAttnItem(String kind, String name) {
    return '$kind: $name';
  }

  @override
  String get syncKindTask => 'Tarea';

  @override
  String get syncKindSubtask => 'Subtarea';

  @override
  String get syncKindProject => 'Proyecto';

  @override
  String get syncKindArea => 'Área';

  @override
  String get syncKindTag => 'Etiqueta';

  @override
  String get syncKindTaskTag => 'Etiqueta de una tarea';

  @override
  String get syncKindRepeat => 'Regla de repetición';

  @override
  String get syncKindRepeatException => 'Excepción de repetición';

  @override
  String get syncKindReminder => 'Recordatorio';

  @override
  String get syncKindOther => 'Elemento';

  @override
  String get syncFieldNotes => 'las notas';

  @override
  String get syncFieldDescription => 'la descripción';

  @override
  String get syncFieldOther => 'el texto';

  @override
  String syncConflictBody(String field) {
    return 'Dos dispositivos cambiaron $field al mismo tiempo. Se muestra el cambio más reciente. Esta versión anterior se conserva aquí para que puedas copiarla de vuelta:';
  }

  @override
  String get syncConflictEmpty => '(vacío)';

  @override
  String get syncParkedClock =>
      'Enviado por un dispositivo cuyo reloj está más de un día adelantado. Retenido hasta que se corrija su reloj.';

  @override
  String get syncParkedMissingParent =>
      'Esperando el proyecto o la tarea a la que pertenece. Se aplica automáticamente cuando llegue.';

  @override
  String get syncParkedAwaitingSurvivor =>
      'Esperando a combinarse con un duplicado. Se aplica automáticamente.';

  @override
  String get syncParkedQuarantine =>
      'Enviado por un dispositivo que estuvo ausente mucho tiempo. Retenido para que los elementos eliminados no puedan volver.';

  @override
  String get syncParkedConstraint =>
      'No se pudo aplicar porque choca con algo de este dispositivo, por ejemplo el mismo nombre. Se conserva y no se eliminó nada.';

  @override
  String get syncOffTitle => 'Desactivar sincronización';

  @override
  String get syncOffBody =>
      'Detiene la sincronización en este dispositivo y olvida el código de emparejamiento. Tus datos se quedan aquí. Los otros dispositivos siguen esperando a este hasta 83 días; usa Olvidar en ellos para evitarlo.';

  @override
  String get syncOffButton => 'Desactivar sincronización en este dispositivo';

  @override
  String get syncOffConfirmTitle => '¿Desactivar la sincronización?';

  @override
  String get syncOffConfirmBody =>
      'Este dispositivo deja de sincronizar y olvida el código de emparejamiento. Para volver a sincronizar tendrás que escribir el código otra vez.';

  @override
  String get syncOffConfirm => 'Desactivar';

  @override
  String get calToday => 'Hoy';

  @override
  String get calAddTask => 'Agregar tarea';

  @override
  String get calPreviousWeek => 'Semana anterior';

  @override
  String get calNextWeek => 'Semana siguiente';

  @override
  String get calPreviousDays => 'Tres días anteriores';

  @override
  String get calNextDays => 'Tres días siguientes';

  @override
  String get calPreviousDay => 'Día anterior';

  @override
  String get calNextDay => 'Día siguiente';

  @override
  String calRangeTitle(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString a $endString';
  }

  @override
  String calDayTitle(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.yMMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calWeekNumber(int week) {
    return 'Semana $week';
  }

  @override
  String get calFilterTasks => 'Tareas';

  @override
  String get calFilterRepeating => 'Repetitivas';

  @override
  String get calFilterFocus => 'Sesiones de enfoque';

  @override
  String get calMoreLabel => 'Filtros y más';

  @override
  String get calAllDay => 'Todo el día';

  @override
  String calAllDayMore(int count) {
    return '+$count más';
  }

  @override
  String get calFocusUntitled => 'Sesión de enfoque';

  @override
  String calTime(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String calHour(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.j(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String calTimeRange(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.jm(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.jm(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString a $endString';
  }

  @override
  String calDayLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('E d', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calDaySemantics(DateTime date, String isToday, int count) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.selectLogic(
      isToday,
      {
        'yes': ', hoy',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
      zero: 'nada planeado',
    );
    return '$dateString$_temp0, $_temp1';
  }

  @override
  String calDayTotals(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    return '$_temp0, $time';
  }

  @override
  String calBlockLabel(String kind, String title, String range) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'focus': 'Sesión de enfoque, $title, $range',
        'repeat': '$title, repetitiva, $range',
        'done': '$title, hecha, $range',
        'other': '$title, $range',
      },
    );
    return '$_temp0';
  }

  @override
  String calGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Cuadrícula de horas desde el $dateString';
  }

  @override
  String calSlotLabel(DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Colocar el $dayString a las $timeString';
  }

  @override
  String get calMoveEarlier => 'Adelantar 15 minutos';

  @override
  String get calMoveLater => 'Atrasar 15 minutos';

  @override
  String get calMovePreviousDay => 'Mover al día anterior';

  @override
  String get calMoveNextDay => 'Mover al día siguiente';

  @override
  String get calLonger => 'Alargar 15 minutos';

  @override
  String get calShorter => 'Acortar 15 minutos';

  @override
  String get calStripLabel => 'Días de esta semana';

  @override
  String calStripWeekday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.E(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calStripDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.d(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calEmptyPointer =>
      'No hay nada planeado en esta vista. Arrastra sobre un día para agregar un bloque.';

  @override
  String get calEmptyTouch =>
      'No hay nada planeado en esta vista. Toca una hora para agregar un bloque.';

  @override
  String get calLoadErrorTitle => 'No se pudo cargar el calendario';

  @override
  String get calLoadError =>
      'Tus tareas están a salvo. Inténtalo de nuevo en un momento.';

  @override
  String get calRetry => 'Intentar de nuevo';

  @override
  String get calCreateTitle => 'Nueva tarea';

  @override
  String calCreateWhen(DateTime date, String range) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString, $range';
  }

  @override
  String get calCreateLabel => 'Título de la tarea';

  @override
  String get calCreateHint => '¿Qué es?';

  @override
  String get calCreateAdd => 'Agregar';

  @override
  String get calCreateCancel => 'Cancelar';

  @override
  String get calCreateNeedsTitle => 'Primero escribe un título.';

  @override
  String get calEditorStart => 'Empieza a las';

  @override
  String get calEditorLength => 'Duración';

  @override
  String get calEditorLengthInvalid =>
      'Escribe una duración como 45m o 1h 30m.';

  @override
  String get calEditorInvalid =>
      'Define una hora de inicio y una duración que terminen antes de la medianoche.';

  @override
  String get calEditorSave => 'Guardar';

  @override
  String get calEditorOpen => 'Abrir tarea';

  @override
  String get calEditorComplete => 'Marcar como hecha';

  @override
  String get calEditorReopen => 'Marcar como no hecha';

  @override
  String get calEditorUnschedule => 'Quitar del calendario';

  @override
  String calToastScheduled(String title) {
    return '$title programada.';
  }

  @override
  String calToastMoved(String title) {
    return '$title movida.';
  }

  @override
  String calToastResized(String title) {
    return 'Se cambió la duración de $title.';
  }

  @override
  String calToastUpdated(String title) {
    return '$title actualizada.';
  }

  @override
  String calToastUnscheduled(String title) {
    return 'Se quitó $title del calendario.';
  }

  @override
  String calToastMovedToDay(String title) {
    return '$title se movió a otro día.';
  }

  @override
  String calToastAdded(String title) {
    return '$title agregada.';
  }

  @override
  String calToastDone(String title) {
    return '$title marcada como hecha.';
  }

  @override
  String calToastReopened(String title) {
    return '$title marcada como no hecha.';
  }

  @override
  String get calModeLabel => 'Vista del calendario';

  @override
  String get calModeWeek => 'Semana';

  @override
  String get calModeMonth => 'Mes';

  @override
  String calMonthTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calPreviousMonth => 'Mes anterior';

  @override
  String get calNextMonth => 'Mes siguiente';

  @override
  String calMonthGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Mes de $dateString';
  }

  @override
  String get calOverdue => 'Atrasadas';

  @override
  String calMonthMore(int count) {
    return '+$count más';
  }

  @override
  String calMonthCellLabel(DateTime date, String isToday, int count,
      String density, String overdue) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.selectLogic(
      isToday,
      {
        'yes': ', hoy',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
      zero: 'nada planeado',
    );
    String _temp2 = intl.Intl.selectLogic(
      density,
      {
        'none': '',
        'light': ', carga ligera',
        'moderate': ', carga moderada',
        'heavy': ', carga alta',
        'other': ', carga muy alta',
      },
    );
    String _temp3 = intl.Intl.selectLogic(
      overdue,
      {
        'yes': ', atrasada',
        'other': '',
      },
    );
    return '$dateString$_temp0, $_temp1$_temp2$_temp3';
  }

  @override
  String get calMonthEmpty =>
      'No hay nada planeado este mes. Elige un día para agregar una tarea.';

  @override
  String calMonthSummary(String summary) {
    return 'Este mes: $summary';
  }

  @override
  String calDetailTitle(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calDetailEmptyTitle => 'Nada planeado';

  @override
  String get calDetailEmpty => 'No hay nada en este día.';

  @override
  String get calDetailAdd => 'Agregar tarea';

  @override
  String get calDetailRepeats => 'Se repite';

  @override
  String get calDetailMove => 'Mover a otro día';

  @override
  String calDetailMoveTo(String title) {
    return 'Mover $title a otro día';
  }

  @override
  String get energyTitle => 'Zonas de energía';

  @override
  String get energyBack => 'Atrás';

  @override
  String get energyIntro =>
      'Marca los tramos de tu día en que tu energía es alta, buena o baja. El plan diario los muestra detrás de tu horario.';

  @override
  String get energyLevelPeak => 'Energía máxima';

  @override
  String get energyLevelGood => 'Buena energía';

  @override
  String get energyLevelLow => 'Poca energía';

  @override
  String get energyShortPeak => 'Máxima';

  @override
  String get energyShortGood => 'Buena';

  @override
  String get energyShortLow => 'Baja';

  @override
  String energyZoneSemantics(String level, String range) {
    return '$level, $range';
  }

  @override
  String energyNow(String level, String range) {
    return 'Ahora: $level, $range';
  }

  @override
  String get energyNowNone => 'Ninguna zona cubre esta hora del día.';

  @override
  String get energyTimelineLabel => 'Zonas de energía a lo largo de 24 horas';

  @override
  String energyLevelField(String range) {
    return 'Nivel de energía, $range';
  }

  @override
  String get energyStart => 'Empieza';

  @override
  String get energyEnd => 'Termina';

  @override
  String energyFieldLabel(String field, String range) {
    return '$field, $range';
  }

  @override
  String energyRemove(String range) {
    return 'Quitar zona $range';
  }

  @override
  String get energyAdd => 'Agregar zona';

  @override
  String get energyAddFull =>
      'Todo el día está cubierto. Acorta una zona para hacer espacio.';

  @override
  String get energyUseDefault => 'Usar el perfil predeterminado';

  @override
  String get energyEmptyTitle => 'Aún no hay zonas de energía';

  @override
  String get energyEmptyBody =>
      'Agrega los tramos del día en que rindes mejor, o empieza con un valor razonable: alta por la mañana, baja por la tarde, buena por la noche.';

  @override
  String get energyProblemTitle => 'No se hizo ese cambio';

  @override
  String energyOverlap(
      String levelA, String rangeA, String levelB, String rangeB) {
    return 'Las zonas no pueden superponerse: $levelA, $rangeA y $levelB, $rangeB. No se cambió nada.';
  }

  @override
  String get energyInvalidRange => 'El fin debe ser posterior al inicio.';

  @override
  String energyToastRemoved(String level, String range) {
    return 'Se quitó $level, $range.';
  }

  @override
  String get energyToastReset => 'Se restableció el perfil predeterminado.';

  @override
  String get energyLoadErrorTitle =>
      'No se pudieron cargar las zonas de energía';

  @override
  String get energyLoadError =>
      'Tus zonas están a salvo. Inténtalo de nuevo en un momento.';

  @override
  String get energyRowTitle => 'Zonas de energía';

  @override
  String get energyRowBody =>
      'Cuándo tu energía es alta o baja, para planear el día';

  @override
  String get energySectionTitle => 'Planificación';

  @override
  String get planTitle => 'Plan diario';

  @override
  String get planPickDay => 'Elige un día';

  @override
  String get planNow => 'Ahora';

  @override
  String get planEnergyLink => 'Zonas de energía';

  @override
  String get planFromCalendar => 'Planear este día';

  @override
  String get planCapacityTitle => 'Capacidad';

  @override
  String planCapacityLine(String planned, String available) {
    return 'Planeado $planned de $available';
  }

  @override
  String planCapacityWindow(String window) {
    return '$window';
  }

  @override
  String planCapacityBar(String planned, String available) {
    return '$planned planeados de $available';
  }

  @override
  String planCapacityFree(String time) {
    return '$time libres';
  }

  @override
  String planCapacityOver(String time) {
    return '$time de más';
  }

  @override
  String get planOverCommittedTitle =>
      'Has planeado más de lo que cabe en el día';

  @override
  String planOverCommitted(String planned, String available) {
    return 'Hay $planned planeados y la jornada tiene $available. Mueve algo a otro día o acorta un bloque.';
  }

  @override
  String planDoubleBooked(String time) {
    return '$time está ocupado dos veces: los bloques se superponen.';
  }

  @override
  String planPeakOver(String asked, String exists) {
    return 'Hay $asked planeados en horas de energía máxima, y solo existen $exists.';
  }

  @override
  String get planUnscheduledTitle => 'Tareas sin programar';

  @override
  String get planSheetHandle =>
      'Cambiar tamaño de la lista de tareas sin programar';

  @override
  String get planUnscheduledTabs => 'Filtrar por prioridad';

  @override
  String get planTabAll => 'Todas';

  @override
  String get planTabHigh => 'Alta';

  @override
  String get planTabMedium => 'Media';

  @override
  String get planTabLow => 'Baja';

  @override
  String get planUnscheduledEmpty =>
      'No queda nada por programar para este día.';

  @override
  String get planTabEmpty => 'No hay nada con esta prioridad.';

  @override
  String planPlaceLabel(String title) {
    return 'Colocar $title en el día';
  }

  @override
  String get planNoEstimate => 'Sin estimación';

  @override
  String planOpenCandidates(int count) {
    return 'Sin programar ($count)';
  }

  @override
  String planPlacing(String title) {
    return 'Elige una hora para $title.';
  }

  @override
  String get planPlacingCancel => 'Cancelar';

  @override
  String get planEmptyPointer =>
      'Aún no hay nada programado. Arrastra una tarea de la lista a la cuadrícula, o selecciónala y elige una hora.';

  @override
  String get planEmptyTouch =>
      'Aún no hay nada programado. Abre la lista, elige una tarea y toca una hora.';

  @override
  String get planBackToList => 'Volver a la lista';

  @override
  String get planLoadErrorTitle => 'No se pudo cargar el plan';

  @override
  String get planLoadError =>
      'Tus tareas están a salvo. Inténtalo de nuevo en un momento.';

  @override
  String get viewmodeLabel => 'Vista';

  @override
  String get viewmodeList => 'Lista';

  @override
  String get viewmodeBoard => 'Tablero';

  @override
  String get kanbanBoardLabel => 'Tablero de tareas por estado';

  @override
  String get kanbanMovePrevious => 'Mover a la columna anterior';

  @override
  String get kanbanMoveNext => 'Mover a la columna siguiente';

  @override
  String get kanbanMoveUp => 'Subir en la columna';

  @override
  String get kanbanMoveDown => 'Bajar en la columna';

  @override
  String get kanbanDropHere => 'Suelta aquí';

  @override
  String get kanbanEmptyOpen => 'Aún no hay nada aquí.';

  @override
  String get kanbanEmptyClosed => 'Nada cerrado últimamente.';

  @override
  String kanbanClosedNote(int days) {
    return 'Hechas y Canceladas muestran los últimos $days días.';
  }

  @override
  String kanbanMovedTo(String title, String column) {
    return '$title se movió a $column.';
  }

  @override
  String get kanbanMoveStale =>
      'Esa tarea cambió en otro lugar, así que no se movió. El tablero muestra cómo está ahora.';

  @override
  String get kanbanMoveFailed =>
      'No se pudo mover la tarea. Se queda donde estaba.';

  @override
  String kanbanCardLabel(String title, String column) {
    return '$title, $column';
  }

  @override
  String kanbanCardMenu(String title) {
    return 'Acciones de $title';
  }

  @override
  String get kanbanMoveToColumn => 'Mover a la columna';

  @override
  String get kanbanAddTask => 'Agregar tarea';

  @override
  String kanbanAddLabel(String column) {
    return 'Nueva tarea en $column';
  }

  @override
  String get kanbanAddHint => 'Título de la tarea';

  @override
  String get kanbanAddCancel => 'Cancelar agregar una tarea';

  @override
  String get tasktableViewName => 'Tabla';

  @override
  String get tasktableLabel => 'Tabla de tareas';

  @override
  String get tasktableColTask => 'Tarea';

  @override
  String get tasktableColProject => 'Proyecto';

  @override
  String get tasktableColTags => 'Etiquetas';

  @override
  String get tasktableColPriority => 'Prioridad';

  @override
  String get tasktableColDue => 'Vence';

  @override
  String get tasktableColEstimate => 'Estimación';

  @override
  String get tasktableColStatus => 'Estado';

  @override
  String get tasktableColSubtasks => 'Subtareas';

  @override
  String get tasktableSelectAll => 'Seleccionar todas las tareas';

  @override
  String tasktableHeaderAsc(String column) {
    return '$column, orden ascendente';
  }

  @override
  String tasktableHeaderDesc(String column) {
    return '$column, orden descendente';
  }

  @override
  String get tasktableWiden => 'Ensanchar la columna';

  @override
  String get tasktableNarrow => 'Estrechar la columna';

  @override
  String tasktableEditStatus(String title) {
    return 'Estado de $title';
  }

  @override
  String tasktableEditPriority(String title) {
    return 'Prioridad de $title';
  }

  @override
  String tasktableEditEstimate(String title) {
    return 'Estimación de $title';
  }

  @override
  String get tasktableEstimateHint => 'Por ejemplo, 45m o 1h 30m';

  @override
  String get tasktableEstimateInvalid =>
      'Escribe una duración como 45m o 1h 30m.';

  @override
  String tasktableStatusSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Estado actualizado en $count tareas.',
      one: 'Estado actualizado en $count tarea.',
    );
    return '$_temp0';
  }

  @override
  String tasktableEstimateSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Estimación actualizada en $count tareas.',
      one: 'Estimación actualizada en $count tarea.',
    );
    return '$_temp0';
  }

  @override
  String tasktableCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '$count tarea',
    );
    return '$_temp0';
  }

  @override
  String get tasktableTooNarrow =>
      'La tabla necesita una ventana más ancha, así que tus tareas se muestran como lista.';

  @override
  String get capparseHeading => 'Encontrado en tu texto';

  @override
  String get capparseTeach =>
      'Escribe con naturalidad (por ahora solo se entiende inglés): tomorrow at 4pm, p1 a p5, +proyecto, @etiqueta, #categoría, ~30m, every weekday.';

  @override
  String get capparseTypeDate => 'Fecha';

  @override
  String get capparseTypeTime => 'Hora';

  @override
  String get capparseTypeEstimate => 'Estimación';

  @override
  String get capparseTypePriority => 'Prioridad';

  @override
  String get capparseTypeProject => 'Proyecto';

  @override
  String get capparseTypeTag => 'Etiqueta';

  @override
  String get capparseTypeCategory => 'Categoría';

  @override
  String get capparseTypeRepeat => 'Repetición';

  @override
  String get capparseStateDetected => 'encontrado';

  @override
  String get capparseStateConfirmed => 'confirmado';

  @override
  String get capparseStateRejected => 'dejado como texto';

  @override
  String get capparseStateChoose => 'requiere tu elección';

  @override
  String get capparseHintDetected =>
      'Pulsa Enter para confirmar, Supr para dejarlo como texto.';

  @override
  String get capparseHintConfirmed => 'Pulsa Supr para dejarlo como texto.';

  @override
  String get capparseHintRejected => 'Pulsa Enter para usarlo otra vez.';

  @override
  String get capparseHintChoose => 'Pulsa Enter para elegir.';

  @override
  String capparseChipSemantic(
      String type, String value, String state, String hint) {
    return '$type, $value, $state. $hint';
  }

  @override
  String capparseRemove(String type) {
    return 'Dejar $type como texto';
  }

  @override
  String capparseNewProject(String name) {
    return 'Nuevo proyecto $name';
  }

  @override
  String capparseCreateProject(String name) {
    return 'Crear proyecto $name';
  }

  @override
  String capparseUseReading(String value) {
    return 'Usar $value';
  }

  @override
  String get capparseKeepText => 'Dejar como texto';

  @override
  String capparseChoiceMenu(String type) {
    return 'Elegir para $type';
  }

  @override
  String capparseDestinationNew(String name) {
    return 'Va a un proyecto nuevo, $name';
  }

  @override
  String get capparseNeedsTitle =>
      'Agrega qué es la tarea, además de los detalles encontrados arriba.';

  @override
  String capparseRepeatOffer(String frequency) {
    return '¿Quieres que se repita? Encontrado: $frequency.';
  }

  @override
  String get capparseRepeatAction => 'Configurar repetición';

  @override
  String get habitsTitle => 'Hábitos';

  @override
  String get habitsAdd => 'Agregar hábito';

  @override
  String habitsSummaryToday(int done, int due) {
    return '$done de $due que vencen hoy están hechos';
  }

  @override
  String get habitsSummaryNoneDue => 'Nada vence hoy';

  @override
  String habitsSummaryStreaks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rachas activas',
      one: '1 racha activa',
    );
    return '$_temp0';
  }

  @override
  String habitsSummaryArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hábitos archivados',
      one: '1 hábito archivado',
    );
    return '$_temp0';
  }

  @override
  String get habitsSummarySeparator => ',';

  @override
  String habitsShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count hábitos archivados',
      one: 'Mostrar 1 hábito archivado',
    );
    return '$_temp0';
  }

  @override
  String get habitsHideArchived => 'Ocultar hábitos archivados';

  @override
  String get habitsUnarchive => 'Devolver a la lista';

  @override
  String get habitsAllArchived =>
      'Todos los hábitos están archivados. Restaura uno abajo para volver a seguirlo.';

  @override
  String get habitsColHabit => 'Hábito';

  @override
  String get habitsColStreak => 'Racha';

  @override
  String get habitsColBest => 'Mejor';

  @override
  String get habitsColRate => 'Tasa';

  @override
  String habitsColDays(int days) {
    return 'Últimos $days días';
  }

  @override
  String habitsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Día $count',
      one: 'Día $count',
      zero: 'Listo para el día 1',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakLine(String current, String best) {
    return 'Racha: $current, mejor $best';
  }

  @override
  String habitsStreakLineRest(String current, String best) {
    return 'Racha: $current, mejor $best. Hoy no toca.';
  }

  @override
  String habitsRateText(int percent) {
    return '$percent%';
  }

  @override
  String habitsRateSemantics(int percent, int days) {
    return 'Se completó el $percent por ciento de los días en los últimos $days días';
  }

  @override
  String habitsToggleLabel(String name) {
    return 'Hecho hoy: $name';
  }

  @override
  String get habitsAtRisk => 'En riesgo';

  @override
  String habitsNudgeOne(String name, int day) {
    return '$name toca hoy. Al marcarlo llega al día $day de su racha.';
  }

  @override
  String habitsNudgeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hoy tocan $count hábitos con racha.',
      one: 'Hoy toca 1 hábito con racha.',
    );
    return '$_temp0 Al marcarlos, las rachas siguen.';
  }

  @override
  String get habitsNudgeHide => 'Ocultar por hoy';

  @override
  String habitsChallengeBadge(int done, int target) {
    return 'Reto $done de $target';
  }

  @override
  String habitsStripLabel(String name, int days) {
    return '$name, los últimos $days días';
  }

  @override
  String habitsCellLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString, $state';
  }

  @override
  String get habitsStateDone => 'hecho';

  @override
  String get habitsStateSkipped => 'omitido';

  @override
  String get habitsStateMissed => 'fallado';

  @override
  String get habitsStateNotScheduled => 'no programado';

  @override
  String get habitsStateFuture => 'por hacer';

  @override
  String habitsMenuLabel(String name) {
    return 'Acciones de $name';
  }

  @override
  String get habitsMenuDay => 'Registrar u omitir un día';

  @override
  String get habitsMenuEdit => 'Editar';

  @override
  String get habitsMenuMoveUp => 'Subir';

  @override
  String get habitsMenuMoveDown => 'Bajar';

  @override
  String get habitsMenuArchive => 'Archivar';

  @override
  String get habitsMenuDelete => 'Eliminar';

  @override
  String get habitsCancel => 'Cancelar';

  @override
  String get habitsClose => 'Cerrar';

  @override
  String get habitsRetry => 'Intentar de nuevo';

  @override
  String get habitsLoadErrorTitle => 'No se pudieron cargar tus hábitos';

  @override
  String get habitsLoadError =>
      'No se perdió nada. Inténtalo de nuevo en un momento.';

  @override
  String get habitsEmptyTitle => 'Sigue los hábitos que repites';

  @override
  String get habitsEmptyBody =>
      'Un hábito es algo que haces en los días de la semana que elijas. Márcalo cada día y su racha y su tasa se calculan a partir de los días que lo hiciste.';

  @override
  String get habitsStartersTitle => 'O empieza con uno de estos';

  @override
  String habitsStarterAdd(String name) {
    return 'Agregar $name';
  }

  @override
  String get habitsStarterWater => 'Beber agua';

  @override
  String get habitsStarterWalk => 'Salir a caminar';

  @override
  String get habitsStarterRead => 'Leer';

  @override
  String get habitsStarterStretch => 'Estirarme';

  @override
  String get habitsStarterJournal => 'Escribir en un diario';

  @override
  String habitsDayTitle(String name) {
    return 'Registrar un día de $name';
  }

  @override
  String get habitsDayDate => 'Día';

  @override
  String habitsDayState(String state) {
    return 'Este día: $state';
  }

  @override
  String get habitsDayMarkDone => 'Marcar como hecho';

  @override
  String get habitsDayRemoveDone => 'Quitar cumplimiento';

  @override
  String get habitsDaySkip => 'Omitir este día';

  @override
  String get habitsDayUpdateSkip => 'Actualizar omisión';

  @override
  String get habitsDayRemoveSkip => 'Quitar omisión';

  @override
  String get habitsSkipReason => 'Motivo';

  @override
  String get habitsSkipReasonHint => 'Viaje, enfermedad, día de descanso';

  @override
  String habitsToastDone(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$name marcado como hecho el $dateString';
  }

  @override
  String habitsToastRemoved(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Se quitó el cumplimiento de $name del $dateString';
  }

  @override
  String habitsToastSkipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$name omitido el $dateString';
  }

  @override
  String habitsToastUnskipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Se quitó la omisión de $name del $dateString';
  }

  @override
  String habitsToastArchived(String name) {
    return '$name archivado';
  }

  @override
  String habitsToastUnarchived(String name) {
    return '$name volvió a la lista';
  }

  @override
  String habitsToastDeleted(String name) {
    return '$name eliminado';
  }

  @override
  String habitsDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get habitsDeleteMessage =>
      'El hábito y su historial salen de la lista. Puedes deshacerlo durante unos minutos.';

  @override
  String get habitsDeleteConfirm => 'Eliminar hábito';

  @override
  String get habitsDeleteCompletions => 'Días completados';

  @override
  String get habitsDeleteSkips => 'Días omitidos';

  @override
  String get habitsDeleteChallenges => 'Retos';

  @override
  String get habitsFormTitleNew => 'Nuevo hábito';

  @override
  String get habitsFormTitleEdit => 'Editar hábito';

  @override
  String get habitsFormResize => 'Cambiar tamaño del formulario del hábito';

  @override
  String get habitsFormCreate => 'Agregar hábito';

  @override
  String get habitsFormMoreShow => 'Más opciones';

  @override
  String get habitsFormMoreHide => 'Menos opciones';

  @override
  String get habitsFormSave => 'Guardar';

  @override
  String get habitsFieldName => 'Nombre';

  @override
  String get habitsFieldDescription => 'Descripción';

  @override
  String get habitsFieldOptional => 'Opcional';

  @override
  String get habitsFieldDays => 'Repetir en';

  @override
  String get habitsFieldColour => 'Color';

  @override
  String get habitsFieldIcon => 'Ícono';

  @override
  String get habitsFieldStart => 'Fecha de inicio';

  @override
  String get habitsFieldReminder => 'Hora del recordatorio';

  @override
  String get habitsReminderNone => 'Sin recordatorio';

  @override
  String get habitsFieldShields => 'Escudos';

  @override
  String get habitsShieldsHelp =>
      'Un escudo cubre un día fallado para que no rompa la racha.';

  @override
  String get habitsFieldStack => 'Hacer después de';

  @override
  String get habitsStackNone => 'Ningún hábito antes';

  @override
  String get habitsStackCycle =>
      'Eso haría que los hábitos se sigan unos a otros en círculo.';

  @override
  String get habitsErrorNameRequired => 'Ponle un nombre al hábito.';

  @override
  String habitsErrorNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String get habitsErrorDaysRequired => 'Elige al menos un día.';

  @override
  String get habitsMenuDetail => 'Abrir detalles';

  @override
  String get habitsMenuChallenge => 'Iniciar un reto';

  @override
  String get habitsRoutineLink => 'Rutina diaria';

  @override
  String get habitdBack => 'Todos los hábitos';

  @override
  String get habitdEdit => 'Editar';

  @override
  String get habitdUnavailableAction => 'Ir a Hábitos';

  @override
  String get habitdRetry => 'Intentar de nuevo';

  @override
  String get habitdChartError =>
      'No se pudo dibujar esta sección. Tus datos están a salvo.';

  @override
  String get habitdFactStreak => 'Racha actual';

  @override
  String get habitdFactLongest => 'Racha más larga';

  @override
  String get habitdFactTotal => 'Total de cumplimientos';

  @override
  String get habitdFactRate => 'Últimos 30 días';

  @override
  String get habitdFactBestDay => 'Mejor día de la semana';

  @override
  String get habitdFactShields => 'Escudos usados';

  @override
  String get habitdFactNone => 'Todavía no';

  @override
  String habitdBestDayValue(String day, int done, int eligible) {
    return '$day, $done de $eligible';
  }

  @override
  String habitdShieldsValue(int used, int total) {
    return '$used de $total';
  }

  @override
  String get habitdCalendarTitle => 'Calendario';

  @override
  String get habitdYearPrev => 'Año anterior';

  @override
  String get habitdYearNext => 'Año siguiente';

  @override
  String get habitdPickDay => 'Elige un día';

  @override
  String habitdHeatmapLabel(int year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días hechos',
      one: '1 día hecho',
    );
    return '$year: $_temp0';
  }

  @override
  String get habitdCalendarEmpty =>
      'Aún no hay nada registrado para este hábito. Márcalo en la lista, o elige un día arriba para llenar el calendario.';

  @override
  String get habitdLegendDone => 'Hecho';

  @override
  String get habitdLegendSkipped => 'Omitido';

  @override
  String get habitdLegendMissed => 'Fallado';

  @override
  String get habitdLegendNotScheduled => 'No programado';

  @override
  String get habitdWeeklyTitle => 'Por semana';

  @override
  String get habitdMonthlyTitle => 'Por mes';

  @override
  String habitdWeekShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String habitdMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String habitdBarWeek(DateTime date, int done, int eligible) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Semana del $dateString: $done de $eligible días';
  }

  @override
  String habitdBarWeekNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Semana del $dateString: no hay días que contar';
  }

  @override
  String habitdBarMonth(DateTime date, int done, int eligible) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: $done de $eligible días';
  }

  @override
  String habitdBarMonthNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: no hay días que contar';
  }

  @override
  String get habitdSkipsTitle => 'Días omitidos';

  @override
  String get habitdSkipsEmpty => 'No se omitió ningún día.';

  @override
  String get habitdSkipNoReason => 'Sin motivo';

  @override
  String get chalTitle => 'Retos';

  @override
  String get chalStart => 'Iniciar un reto';

  @override
  String get chalEmpty =>
      'No hay un reto activo. Elige un número de días con los que comprometerte y sigue tu progreso aquí.';

  @override
  String chalProgress(int done, int target) {
    return '$done de $target días';
  }

  @override
  String chalDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String chalDates(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString a $endString';
  }

  @override
  String get chalDayGridLabel => 'Días del reto';

  @override
  String chalDayLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString, $state';
  }

  @override
  String get chalAbandon => 'Abandonar reto';

  @override
  String chalAbandonTitle(String title) {
    return '¿Abandonar $title?';
  }

  @override
  String get chalAbandonMessage =>
      'Pasa a tus retos anteriores como abandonado. Los días que completaste se conservan.';

  @override
  String get chalAbandonConfirm => 'Abandonar';

  @override
  String chalToastAbandoned(String title) {
    return '$title abandonado';
  }

  @override
  String get chalHistoryTitle => 'Retos anteriores';

  @override
  String get chalStatusActive => 'Activo';

  @override
  String get chalStatusCompleted => 'Completado';

  @override
  String get chalStatusFailed => 'Fallido';

  @override
  String get chalStatusAbandoned => 'Abandonado';

  @override
  String chalFormTitle(String habit) {
    return 'Iniciar un reto para $habit';
  }

  @override
  String get chalFormResize => 'Cambiar tamaño del formulario del reto';

  @override
  String get chalFormCreate => 'Iniciar reto';

  @override
  String get chalFieldTitle => 'Nombre';

  @override
  String get chalFieldTarget => 'Días por completar';

  @override
  String get chalFieldStart => 'Empieza';

  @override
  String get chalFieldEnd => 'Termina';

  @override
  String chalDefaultTitle(int count) {
    return 'Reto de $count días';
  }

  @override
  String get chalErrorTitle => 'Ponle un nombre al reto.';

  @override
  String get chalErrorTarget => 'Escribe un número de días del 1 al 366.';

  @override
  String get chalErrorEnd => 'El fin no puede ser anterior al inicio.';

  @override
  String get chalErrorWindow =>
      'El periodo es más corto que el número de días por completar.';

  @override
  String get routineTitle => 'Rutina diaria';

  @override
  String get routineAdd => 'Agregar elemento';

  @override
  String get routineHabitsLink => 'Hábitos';

  @override
  String get routineCancel => 'Cancelar';

  @override
  String get routineRetry => 'Intentar de nuevo';

  @override
  String get routineLoadErrorTitle => 'No se pudo cargar tu rutina';

  @override
  String get routineLoadError =>
      'No se perdió nada. Inténtalo de nuevo en un momento.';

  @override
  String get routinePrevDay => 'Día anterior';

  @override
  String get routineNextDay => 'Día siguiente';

  @override
  String get routineToday => 'Volver a hoy';

  @override
  String routineDateLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String routineSummary(int done, int total) {
    return '$done de $total hechos';
  }

  @override
  String get routineAllArchived =>
      'Todos los elementos están archivados. Restaura uno abajo para volver a usarlo.';

  @override
  String get routineColToday => 'Hoy';

  @override
  String get routineColItem => 'Elemento';

  @override
  String get routineColStreak => 'Racha';

  @override
  String routineColDays(int days) {
    return 'Últimos $days días';
  }

  @override
  String routineStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Día $count',
      one: 'Día $count',
      zero: 'Listo para el día 1',
    );
    return '$_temp0';
  }

  @override
  String routineTargetText(int count) {
    return '$count al día';
  }

  @override
  String routineCheckLabel(String name) {
    return 'Hecho: $name';
  }

  @override
  String routineDecrease(String name) {
    return 'Menos: $name';
  }

  @override
  String routineIncrease(String name) {
    return 'Más: $name';
  }

  @override
  String routineValueText(int value, int target) {
    return '$value de $target';
  }

  @override
  String routineValueEdit(String name, int value, int target) {
    return 'Definir el valor de $name, ahora $value de $target';
  }

  @override
  String routineOver(int count) {
    return '$count de más';
  }

  @override
  String routineHistoryCell(DateTime date, int value, int target) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: $value de $target';
  }

  @override
  String routineStripLabel(String name, int days) {
    return '$name, los últimos $days días';
  }

  @override
  String get routineHistoryShow => 'Mostrar historial';

  @override
  String get routineHistoryHide => 'Ocultar historial';

  @override
  String routineMenuLabel(String name) {
    return 'Acciones de $name';
  }

  @override
  String get routineMenuSetValue => 'Definir valor';

  @override
  String get routineMenuClear => 'Borrar este día';

  @override
  String get routineMenuEdit => 'Editar';

  @override
  String get routineMenuMoveUp => 'Subir';

  @override
  String get routineMenuMoveDown => 'Bajar';

  @override
  String get routineMenuArchive => 'Archivar';

  @override
  String get routineMenuDelete => 'Eliminar';

  @override
  String routineShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count elementos archivados',
      one: 'Mostrar 1 elemento archivado',
    );
    return '$_temp0';
  }

  @override
  String get routineHideArchived => 'Ocultar elementos archivados';

  @override
  String get routineUnarchive => 'Devolver a la lista';

  @override
  String routineToastArchived(String name) {
    return '$name archivado';
  }

  @override
  String routineToastUnarchived(String name) {
    return '$name volvió a la lista';
  }

  @override
  String routineToastDeleted(String name) {
    return '$name eliminado';
  }

  @override
  String routineDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get routineDeleteMessage =>
      'El elemento y todo lo registrado de él salen de la rutina. Puedes deshacerlo durante unos minutos.';

  @override
  String get routineDeleteConfirm => 'Eliminar elemento';

  @override
  String get routineDeleteLogs => 'Días registrados';

  @override
  String get routineEmptyTitle => 'Una lista corta para cada día';

  @override
  String get routineEmptyBody =>
      'La rutina es para las cosas pequeñas que haces cada día, como tomar vitaminas o beber ocho vasos de agua. A diferencia de un hábito, no tiene horario semanal ni días omitidos: cada día empieza de cero. Para cosas en días elegidos y con protección de racha, usa Hábitos.';

  @override
  String get routineEmptyAction => 'Agregar un elemento';

  @override
  String get routineEmptyHabits => 'Ir a Hábitos';

  @override
  String get routineStartersTitle => 'O empieza con uno de estos';

  @override
  String routineStarterAdd(String name) {
    return 'Agregar $name';
  }

  @override
  String get routineStarterWater => 'Beber agua';

  @override
  String get routineStarterVitamins => 'Tomar vitaminas';

  @override
  String get routineStarterStretch => 'Estirarme';

  @override
  String get routineFormTitleNew => 'Nuevo elemento de rutina';

  @override
  String get routineFormTitleEdit => 'Editar elemento de rutina';

  @override
  String get routineFormResize =>
      'Cambiar tamaño del formulario del elemento de rutina';

  @override
  String get routineFormCreate => 'Agregar elemento';

  @override
  String get routineFormSave => 'Guardar';

  @override
  String get routineFieldName => 'Nombre';

  @override
  String get routineFieldKind => 'Tipo';

  @override
  String get routineKindCheck => 'Marcar';

  @override
  String get routineKindCounter => 'Contador';

  @override
  String get routineFieldTarget => 'Meta por día';

  @override
  String get routineFieldIcon => 'Ícono';

  @override
  String get routineFieldColour => 'Color';

  @override
  String get routineFieldOptional => 'Opcional';

  @override
  String get routineErrorNameRequired => 'Ponle un nombre al elemento.';

  @override
  String routineErrorNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String get routineErrorTarget => 'Escribe un número entero del 1 al 9999.';

  @override
  String routineSetValueTitle(String name) {
    return 'Definir $name';
  }

  @override
  String routineSetValueHint(int target) {
    return 'La meta es $target al día.';
  }

  @override
  String get routineSetValueField => 'Valor';

  @override
  String get routineSetValueSave => 'Guardar';

  @override
  String get routineErrorValue => 'Escribe un número entero, 0 o más.';

  @override
  String get routineMiniTitle => 'Rutina';

  @override
  String routineMiniCount(int done, int total) {
    return '$done de $total';
  }

  @override
  String get routineMiniOpen => 'Abrir rutina';

  @override
  String get fnotifyTitleShortBreak => 'Hora de un descanso corto';

  @override
  String get fnotifyTitleLongBreak => 'Hora de un descanso largo';

  @override
  String get fnotifyTitleBreakOver => 'Terminó el descanso';

  @override
  String get fnotifyBodyWork => 'Tu sesión de enfoque terminó.';

  @override
  String fnotifyBodyWorkTask(String task) {
    return 'Terminaste una sesión de enfoque en $task.';
  }

  @override
  String get fnotifyBodyBreakOver =>
      '¿Listo para la siguiente sesión de enfoque?';

  @override
  String get focusTitle => 'Enfoque';

  @override
  String get focusHistory => 'Historial';

  @override
  String get focusSettings => 'Ajustes del temporizador';

  @override
  String get focusPhaseWork => 'Enfoque';

  @override
  String get focusPhaseShortBreak => 'Descanso corto';

  @override
  String get focusPhaseLongBreak => 'Descanso largo';

  @override
  String get focusPhasePaused => 'En pausa';

  @override
  String get focusPhaseFocusOver => 'Se acabó el tiempo de enfoque';

  @override
  String get focusPhaseBreakOver => 'Terminó el descanso';

  @override
  String get focusPhaseReady => 'Listo para concentrarte';

  @override
  String focusSemantics(String phase) {
    return '$phase';
  }

  @override
  String focusSemanticsTask(String phase, String task) {
    return '$phase, en $task';
  }

  @override
  String get focusStart => 'Iniciar enfoque';

  @override
  String get focusPause => 'Pausar';

  @override
  String get focusResume => 'Reanudar';

  @override
  String get focusSkipToBreak => 'Saltar al descanso';

  @override
  String get focusSkipBreak => 'Saltar descanso';

  @override
  String get focusStartBreak => 'Iniciar el descanso';

  @override
  String get focusStartNextFocus => 'Iniciar enfoque';

  @override
  String get focusStop => 'Detener';

  @override
  String focusCycle(int n, int total) {
    return 'Sesión de enfoque $n de $total en este conjunto';
  }

  @override
  String get focusTaskLabel => 'Tarea en la que trabajar';

  @override
  String get focusTaskHint => 'Sin tarea (sesión libre)';

  @override
  String get focusPickerSearch => 'Buscar tareas';

  @override
  String get focusPickerSearchLabel => 'Buscar tareas';

  @override
  String get focusPickerNoResults => 'Ninguna tarea coincide.';

  @override
  String get focusPickerEmpty => 'No tienes tareas abiertas.';

  @override
  String get focusPickerDone => 'Listo';

  @override
  String get focusPickerClear => 'Sin tarea (sesión libre)';

  @override
  String get focusRecoveredTitle => 'Se restauró tu temporizador';

  @override
  String focusRecoveredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Mientras la app estaba cerrada, terminaron $count fases y se registraron.',
      one: 'Mientras la app estaba cerrada, terminó 1 fase y se registró.',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewTitle => 'Pasó mucho tiempo con la app cerrada';

  @override
  String focusReviewBody(int sessions, String away) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other:
          'Pasaron unos $away, suficiente para $sessions sesiones de enfoque.',
      one: 'Pasaron unos $away, suficiente para 1 sesión de enfoque.',
    );
    return '$_temp0 ¿Quieres contarlas como tiempo de enfoque?';
  }

  @override
  String focusReviewCredit(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: 'Contar $sessions sesiones',
      one: 'Contar 1 sesión',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewDiscard => 'Terminar sin contar';

  @override
  String focusSwitchBanner(String task) {
    return 'Hay una sesión en curso. ¿Cambiar a $task?';
  }

  @override
  String get focusSwitchAction => 'Cambiar';

  @override
  String get focusReplaceTitle => '¿Reemplazar la sesión actual?';

  @override
  String focusReplaceMessage(String task) {
    return 'El tiempo ya trabajado se guarda. Empieza una nueva sesión en $task.';
  }

  @override
  String get focusReplaceMessageFree =>
      'El tiempo ya trabajado se guarda. Empieza una nueva sesión libre.';

  @override
  String get focusReplaceConfirm => 'Reemplazar';

  @override
  String get focusReplaceCancel => 'Mantener la sesión actual';

  @override
  String get focusTodayTitle => 'Hoy';

  @override
  String get focusGoalLabel => 'Meta diaria';

  @override
  String focusGoalFigure(String done, String goal) {
    return '$done de $goal';
  }

  @override
  String get focusGoalMet => 'Meta alcanzada';

  @override
  String focusStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Racha de concentración: día $days',
      one: 'Racha de concentración: día $days',
      zero: 'Racha de concentración: lista para el día 1',
    );
    return '$_temp0';
  }

  @override
  String focusSessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones',
      one: '1 sesión',
    );
    return '$_temp0';
  }

  @override
  String get focusTodaySessions => 'Sesiones de hoy';

  @override
  String get focusTodayEmptyTitle => 'Aún no hay sesiones hoy';

  @override
  String get focusTodayEmptyBody =>
      'Inicia el temporizador para registrar la primera.';

  @override
  String get focusSessionFree => 'Sesión libre';

  @override
  String get focusSessionStopped => 'detenida antes de tiempo';

  @override
  String focusSessionLine(String range, String length) {
    return '$range, $length';
  }

  @override
  String focusSessionDelete(String title) {
    return 'Eliminar sesión $title';
  }

  @override
  String focusToastDeleted(String title) {
    return 'Se eliminó la sesión $title';
  }

  @override
  String get focusSettingsTitle => 'Ajustes del temporizador';

  @override
  String get focusSettingsPresets => 'Preajustes';

  @override
  String get focusPresetClassic => 'Clásico 25 / 5 / 15';

  @override
  String get focusPresetShort => 'Corto 15 / 3 / 10';

  @override
  String get focusPresetDeep => 'Profundo 45 / 10 / 20';

  @override
  String get focusPresetLong => 'Largo 90 / 20 / 30';

  @override
  String get focusSettingsWork => 'Duración del enfoque';

  @override
  String get focusSettingsShort => 'Descanso corto';

  @override
  String get focusSettingsLong => 'Descanso largo';

  @override
  String get focusSettingsEvery => 'Descanso largo tras cuántas sesiones';

  @override
  String get focusSettingsAuto => 'Iniciar la siguiente fase automáticamente';

  @override
  String get focusSettingsAutoHelp =>
      'Si está desactivado, el temporizador espera en cero hasta que continúes.';

  @override
  String get focusSettingsGoal => 'Meta diaria';

  @override
  String get focusSettingsInvalid =>
      'Escribe una duración entre 1 minuto y 4 horas.';

  @override
  String get focusSettingsNote => 'Los cambios se aplican a la siguiente fase.';

  @override
  String get focusSettingsSave => 'Guardar';

  @override
  String get focusLoadErrorTitle => 'No se pudo cargar el temporizador';

  @override
  String get focusLoadError =>
      'Tu sesión está a salvo. Inténtalo de nuevo en un momento.';

  @override
  String get focusRetry => 'Intentar de nuevo';

  @override
  String get fhistTitle => 'Historial de enfoque';

  @override
  String get fhistBack => 'Volver a Enfoque';

  @override
  String get fhistRangeLabel => 'Periodo';

  @override
  String get fhistRange7 => '7 días';

  @override
  String get fhistRange30 => '30 días';

  @override
  String get fhistRange90 => '90 días';

  @override
  String get fhistTotal => 'Tiempo total de enfoque';

  @override
  String get fhistBestDay => 'Mejor día';

  @override
  String fhistBestDayValue(String time, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$time el $dateString';
  }

  @override
  String get fhistStreak => 'Racha actual';

  @override
  String get fhistByTask => 'Por tarea';

  @override
  String get fhistFreeSessions => 'Sesiones libres';

  @override
  String fhistDayHeading(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String fhistDayTotal(String time, String sessions) {
    return '$time en $sessions';
  }

  @override
  String get fhistEmptyTitle => 'Aún no hay sesiones de enfoque';

  @override
  String get fhistEmptyBody =>
      'Las sesiones que termines aparecen aquí, de la más reciente a la más antigua.';

  @override
  String get fhistEmptyRangeTitle => 'No hay nada en este periodo';

  @override
  String get fhistEmptyRangeBody => 'Prueba con un periodo más largo.';

  @override
  String get fhistLoadErrorTitle => 'No se pudo cargar el historial';

  @override
  String get fhistLoadError =>
      'Tus sesiones están a salvo. Inténtalo de nuevo en un momento.';

  @override
  String get fhistRetry => 'Intentar de nuevo';

  @override
  String get fminiRegion => 'Temporizador de enfoque';

  @override
  String get fminiOpen => 'Abrir Enfoque';

  @override
  String get fminiPause => 'Pausar enfoque';

  @override
  String get fminiResume => 'Reanudar enfoque';

  @override
  String get fminiStop => 'Detener enfoque';

  @override
  String get fminiNext => 'Iniciar la siguiente fase';

  @override
  String get fminiRestored => 'Sesión restaurada';

  @override
  String get fminiReview => 'Revisa tu tiempo de enfoque';

  @override
  String get wellTitle => 'Bienestar';

  @override
  String get wellHabitsLink => 'Hábitos';

  @override
  String get wellGoalsButton => 'Metas diarias';

  @override
  String get wellRetry => 'Intentar de nuevo';

  @override
  String get wellCancel => 'Cancelar';

  @override
  String get wellOptional => 'Opcional';

  @override
  String get wellNone => 'Aún no hay';

  @override
  String get wellNothingChanged => 'No ha cambiado nada.';

  @override
  String get wellCardMood => 'Ánimo';

  @override
  String get wellCardSleep => 'Sueño';

  @override
  String get wellCardWater => 'Agua';

  @override
  String get wellCardSteps => 'Pasos';

  @override
  String get wellCardGratitude => 'Gratitud';

  @override
  String wellCardErrorTitle(String card) {
    return 'No se pudo cargar $card';
  }

  @override
  String get wellCardError =>
      'Las demás tarjetas siguen funcionando. Inténtalo de nuevo en un momento.';

  @override
  String wellTrendTitle(int days) {
    return 'Últimos $days días';
  }

  @override
  String wellChartDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String wellNumber(int value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString';
  }

  @override
  String wellCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String wellDurationHm(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String wellDurationHours(int hours) {
    return '$hours h';
  }

  @override
  String wellDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get wellStatAverage => 'Promedio';

  @override
  String get wellStatDailyAverage => 'Promedio diario';

  @override
  String get wellStatStreak => 'Racha actual';

  @override
  String get wellStatGoalStreak => 'Días seguidos cumpliendo la meta';

  @override
  String wellStreakValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
      zero: 'Aún no hay',
    );
    return '$_temp0';
  }

  @override
  String get wellPrevDay => 'Día anterior';

  @override
  String get wellNextDay => 'Día siguiente';

  @override
  String get wellToday => 'Hoy';

  @override
  String get wellGoalReached => 'Meta alcanzada';

  @override
  String get wellGoalsTitle => 'Metas diarias';

  @override
  String get wellGoalsResize => 'Cambiar tamaño de la hoja de metas diarias';

  @override
  String get wellGoalsNote =>
      'Las metas se guardan en este dispositivo y no se comparten con tus otros dispositivos.';

  @override
  String get wellGoalWater => 'Agua, vasos al día';

  @override
  String get wellGoalSteps => 'Pasos al día';

  @override
  String get wellGoalSleep => 'Sueño, horas por noche';

  @override
  String get wellGoalsSave => 'Guardar metas';

  @override
  String wellGoalsErrorNumber(int max) {
    return 'Escribe un número entero del 1 al $max.';
  }

  @override
  String get wellGoalsErrorSleep =>
      'Escribe horas desde 1 minuto hasta 16 horas, por ejemplo 7.5.';

  @override
  String wellWaterLabel(int count, int goal) {
    return '$count de $goal vasos';
  }

  @override
  String get wellWaterMore => 'Un vaso más';

  @override
  String get wellWaterLess => 'Un vaso menos';

  @override
  String wellWaterChartLabel(int days, String average, int logged) {
    return 'Agua en los últimos $days días: $average vasos al día en $logged días registrados.';
  }

  @override
  String wellWaterChartEmpty(int days) {
    return 'No se registró agua en los últimos $days días.';
  }

  @override
  String wellStepsLabel(String count, String goal) {
    return '$count de $goal pasos';
  }

  @override
  String get wellStepsField => 'Pasos de hoy';

  @override
  String get wellStepsHint => 'Escribe tu número de pasos';

  @override
  String get wellStepsSave => 'Guardar pasos';

  @override
  String get wellStepsError => 'Escribe un número entero de pasos, 0 o más.';

  @override
  String wellStepsChartLabel(int days, String average, int logged) {
    return 'Pasos en los últimos $days días: $average al día en $logged días registrados.';
  }

  @override
  String wellStepsChartEmpty(int days) {
    return 'No se registraron pasos en los últimos $days días.';
  }

  @override
  String get wellGratEmpty =>
      'Hoy no has escrito nada. Anota hasta tres cosas por las que te sientes agradecido.';

  @override
  String wellGratCount(int count, int slots) {
    return '$count de $slots escritas hoy';
  }

  @override
  String get wellGratWrite => 'Escribir la gratitud de hoy';

  @override
  String get wellGratEdit => 'Editar las líneas de hoy';

  @override
  String wellGratSheetTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Gratitud del $dateString';
  }

  @override
  String get wellGratResize => 'Cambiar tamaño de la hoja de gratitud';

  @override
  String get wellGratErrorTitle => 'No se pudo cargar la gratitud';

  @override
  String wellGratLine(int number) {
    return 'Línea $number';
  }

  @override
  String get wellGratHint => 'Algo por lo que te sientes agradecido';

  @override
  String get wellGratSave => 'Guardar líneas';

  @override
  String wellGratChartLabel(int days, int total, int daysLogged) {
    return 'Gratitud en los últimos $days días: $total líneas en $daysLogged días.';
  }

  @override
  String wellGratDaysValue(int logged, int days) {
    return '$logged de $days';
  }

  @override
  String get wellGratStatDays => 'Días escritos';

  @override
  String get moodTitle => 'Ánimo';

  @override
  String get moodOpen => 'Historial de ánimo';

  @override
  String get moodLevelAwful => 'Fatal';

  @override
  String get moodLevelBad => 'Mal';

  @override
  String get moodLevelOkay => 'Regular';

  @override
  String get moodLevelGood => 'Bien';

  @override
  String get moodLevelGreat => 'Excelente';

  @override
  String get moodSelectorLabel => 'Cómo te sientes';

  @override
  String get moodPromptToday => '¿Cómo te sientes hoy?';

  @override
  String moodPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '¿Cómo te sentiste el $dateString?';
  }

  @override
  String get moodNotLogged => 'Aún no se ha registrado. Elige cómo te sientes.';

  @override
  String moodLoggedAs(String name) {
    return 'Registrado como $name. Elige otro nivel para cambiarlo.';
  }

  @override
  String get moodNoteField => 'Nota';

  @override
  String get moodNoteHint => 'Agrega una nota';

  @override
  String get moodChooseLevel => 'Primero elige cómo te sientes.';

  @override
  String get moodNothingChanged => 'No ha cambiado nada.';

  @override
  String get moodLog => 'Registrar ánimo';

  @override
  String get moodUpdate => 'Actualizar ánimo';

  @override
  String get moodRemove => 'Quitar registro';

  @override
  String get moodToastUpdated => 'Ánimo actualizado';

  @override
  String get moodToastRemoved => 'Ánimo quitado';

  @override
  String get moodDateField => 'Día';

  @override
  String moodChartTitle(int days) {
    return 'Ánimo, últimos $days días';
  }

  @override
  String moodChartLabel(int days, String average, int logged) {
    return 'Ánimo en los últimos $days días: promedio de $average sobre 5 en $logged días registrados.';
  }

  @override
  String moodChartEmpty(int days) {
    return 'No se registró el ánimo en los últimos $days días.';
  }

  @override
  String moodAverageValue(String value) {
    return '$value de 5';
  }

  @override
  String get moodHistoryTitle => 'Registros';

  @override
  String get moodHistoryEmpty =>
      'No se registró el ánimo en los últimos 30 días. Registra el de hoy arriba para empezar.';

  @override
  String moodHistoryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String moodHistoryRow(String date, String name) {
    return '$date, $name';
  }

  @override
  String moodHistoryRowNote(String date, String name, String note) {
    return '$date, $name. $note';
  }

  @override
  String get sleepTitle => 'Sueño';

  @override
  String get sleepOpen => 'Historial de sueño';

  @override
  String get sleepPromptToday => 'Anoche';

  @override
  String sleepPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'La noche que termina el $dateString';
  }

  @override
  String get sleepNotLogged => 'Anoche aún no se ha registrado.';

  @override
  String sleepLoggedAs(String duration) {
    return 'Registrado: $duration. Cambia las horas para editarlo.';
  }

  @override
  String get sleepBedtime => 'Hora de dormir';

  @override
  String get sleepWake => 'Hora de despertar';

  @override
  String get sleepTimeHint => 'Elige una hora';

  @override
  String sleepDuration(String duration) {
    return 'Dormiste $duration';
  }

  @override
  String get sleepDurationUnknown =>
      'Elige ambas horas para ver cuánto dormiste.';

  @override
  String get sleepCrossesMidnight =>
      'La noche pasó la medianoche: te despertaste al día siguiente.';

  @override
  String get sleepSameTime =>
      'La misma hora dos veces cuenta como 24 horas completas.';

  @override
  String sleepGoalMet(String goal) {
    return 'Meta de $goal cumplida.';
  }

  @override
  String sleepGoalShort(String short, String goal) {
    return '$short menos que la meta de $goal.';
  }

  @override
  String get sleepQualityField => 'Calidad';

  @override
  String get sleepQualityHelp =>
      '1 es mala, 5 es excelente. Elígela otra vez para quitarla.';

  @override
  String get sleepNotesField => 'Notas';

  @override
  String get sleepNotesHint => '¿Cómo dormiste?';

  @override
  String get sleepChooseTimes =>
      'Primero elige una hora de dormir y una de despertar.';

  @override
  String get sleepNothingChanged => 'No ha cambiado nada.';

  @override
  String get sleepLog => 'Registrar sueño';

  @override
  String get sleepUpdate => 'Actualizar sueño';

  @override
  String get sleepRemove => 'Quitar noche';

  @override
  String get sleepToastUpdated => 'Sueño actualizado';

  @override
  String get sleepToastRemoved => 'Sueño quitado';

  @override
  String get sleepDateField => 'Noche que termina el';

  @override
  String sleepGoalButton(String duration) {
    return 'Meta: $duration';
  }

  @override
  String sleepChartTitle(int days) {
    return 'Sueño, últimos $days días';
  }

  @override
  String sleepChartLabel(int days, String average, int logged) {
    return 'Sueño en los últimos $days días: $average por noche en $logged noches registradas.';
  }

  @override
  String sleepChartEmpty(int days) {
    return 'No se registró sueño en los últimos $days días.';
  }

  @override
  String get sleepStatAverage => 'Noche promedio';

  @override
  String get sleepStatConsistency => 'La hora de dormir varía en';

  @override
  String get sleepConsistencyNeedsTwo => 'Necesita 2 noches';

  @override
  String get sleepHistoryTitle => 'Noches';

  @override
  String get sleepHistoryEmpty =>
      'No se registró sueño en los últimos 30 días. Registra anoche arriba para empezar.';

  @override
  String sleepHistoryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String sleepHistoryRow(String date, String duration) {
    return '$date, $duration';
  }

  @override
  String sleepHistoryRowQuality(String date, String duration, int quality) {
    return '$date, $duration, calidad $quality de 5';
  }

  @override
  String sleepHistoryTimes(String bed, String wake) {
    return '$bed a $wake';
  }

  @override
  String get gratTitle => 'Gratitud';

  @override
  String get gratOpen => 'Diario de gratitud';

  @override
  String get gratDateField => 'Día';

  @override
  String get gratTodayTitle => 'Hoy';

  @override
  String gratDayTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get gratEmptyToday =>
      'Hoy aún no has escrito nada. Anota hasta tres cosas por las que te sientes agradecido.';

  @override
  String get gratEmptyDay =>
      'No se escribió nada este día. Puedes agregar líneas ahora.';

  @override
  String gratDayCount(int count, int slots) {
    return '$count de $slots líneas escritas.';
  }

  @override
  String gratFiguresTitle(int days) {
    return 'Los últimos $days días';
  }

  @override
  String get gratFindTitle => 'Buscar un registro';

  @override
  String get gratSearchLabel => 'Buscar en el diario';

  @override
  String get gratSearchHint => 'Busca en tus líneas';

  @override
  String get gratSearchClear => 'Borrar la búsqueda';

  @override
  String gratSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas encontradas',
      one: '1 línea encontrada',
    );
    return '$_temp0';
  }

  @override
  String gratSearchNone(String query) {
    return 'Ninguna línea contiene \"$query\".';
  }

  @override
  String get gratSearchErrorTitle => 'No se pudo hacer la búsqueda';

  @override
  String get gratRandom => 'Mostrar un registro anterior al azar';

  @override
  String get gratRandomNone => 'Aún no hay registros anteriores.';

  @override
  String gratEntryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String gratEntryLabel(String date, String text) {
    return '$date: $text. Abrir ese día.';
  }

  @override
  String get hydrTitle => 'Agua y pasos';

  @override
  String get hydrOpen => 'Agua y pasos';

  @override
  String get hydrOpenWater => 'Historial de agua';

  @override
  String get hydrOpenSteps => 'Historial de pasos';

  @override
  String get hydrDateField => 'Día';

  @override
  String get hydrGoals => 'Definir metas';

  @override
  String get wbrTitle => 'Informe semanal de bienestar';

  @override
  String get wbrOpen => 'Informe semanal';

  @override
  String get wbrPrevWeek => 'Semana anterior';

  @override
  String get wbrNextWeek => 'Semana siguiente';

  @override
  String get wbrThisWeek => 'Esta semana';

  @override
  String get wbrWeekField => 'Semana';

  @override
  String wbrWeekLabel(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString – $endString';
  }

  @override
  String wbrWeekLabelThisYear(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString – $endString';
  }

  @override
  String get wbrLoadErrorTitle => 'No se pudo cargar el informe';

  @override
  String get wbrLoadError =>
      'Tus registros están a salvo. Inténtalo de nuevo en un momento.';

  @override
  String get wbrEmptyTitle => 'No hay nada registrado esta semana';

  @override
  String get wbrEmptyBody =>
      'Un informe necesita al menos un registro. Nada se muestra como cero, porque una semana sin registros no es una mala semana.';

  @override
  String get wbrEmptyAction => 'Abrir bienestar';

  @override
  String get wbrMissingTitle => 'Qué falta';

  @override
  String get wbrMissingMood => 'Ánimo: no hay registros esta semana.';

  @override
  String get wbrMissingSleep => 'Sueño: no hay noches registradas esta semana.';

  @override
  String get wbrMissingWater => 'Agua: no hay vasos registrados esta semana.';

  @override
  String get wbrMissingSteps =>
      'Pasos: no hay conteos de pasos registrados esta semana.';

  @override
  String get wbrMissingGratitude =>
      'Gratitud: no se escribió ninguna línea esta semana.';

  @override
  String get wbrMoodAverage => 'Ánimo promedio';

  @override
  String get wbrSleepAverage => 'Noche promedio';

  @override
  String get wbrSleepTotal => 'Total dormido';

  @override
  String get wbrCountsTitle => 'Agua y pasos';

  @override
  String get wbrWaterAverage => 'Agua por día registrado';

  @override
  String get wbrStepsAverage => 'Pasos por día registrado';

  @override
  String wbrGlasses(String value) {
    return '$value vasos';
  }

  @override
  String get wbrGratitudeLines => 'Líneas escritas';

  @override
  String get wbrLastWeek => 'Semana pasada';

  @override
  String wbrLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas',
      one: '1 línea',
    );
    return '$_temp0';
  }

  @override
  String wbrDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get wbrDaysLoggedLabel => 'Días registrados';

  @override
  String wbrUp(String value) {
    return '$value más que la semana pasada';
  }

  @override
  String wbrDown(String value) {
    return '$value menos que la semana pasada';
  }

  @override
  String get wbrSame => 'Igual que la semana pasada';

  @override
  String get wbrNoPrevious =>
      'No hay nada registrado la semana pasada con qué comparar';

  @override
  String wbrFigureLabel(String label, String value, String comparison) {
    return '$label: $value. $comparison.';
  }

  @override
  String get wbrBurnoutTitle => 'Riesgo de agotamiento, a hoy';

  @override
  String get wbrBurnoutName => 'Riesgo de agotamiento';

  @override
  String get wbrLevelLow => 'Riesgo bajo';

  @override
  String get wbrLevelModerate => 'Riesgo moderado';

  @override
  String get wbrLevelHigh => 'Riesgo alto';

  @override
  String get wbrLevelCritical => 'Riesgo crítico';

  @override
  String get wbrAdviceLow => 'Estás en un estado equilibrado. Sigue así.';

  @override
  String get wbrAdviceModerate =>
      'Algo de tensión. Haz descansos cortos y revisa las tareas atrasadas.';

  @override
  String get wbrAdviceHigh =>
      'Mucha tensión. Reduce tu carga, descansa más y registra tu ánimo cada día.';

  @override
  String get wbrAdviceCritical =>
      'Tensión muy alta. Descansa, habla con alguien de confianza y reduce tus compromisos.';

  @override
  String wbrRiskValue(int percent) {
    return '$percent% de riesgo';
  }

  @override
  String wbrBalance(int score) {
    return 'Equilibrio entre trabajo y vida: $score de 10';
  }

  @override
  String get wbrNotEnough => 'Todavía no hay datos suficientes para saberlo.';

  @override
  String get wbrNeedsMood => 'Registros de ánimo de los últimos 7 días.';

  @override
  String get wbrNeedsSleep => 'Registros de sueño de los últimos 7 días.';

  @override
  String get wbrNeedsFocus => 'Sesiones de enfoque de los últimos 14 días.';

  @override
  String get wbrFactorOverdue => 'Tareas atrasadas';

  @override
  String get wbrFactorMood => 'Ánimo';

  @override
  String get wbrFactorSleep => 'Sueño';

  @override
  String get wbrFactorFocus => 'Días de enfoque';

  @override
  String get wbrNoData => 'Aún no hay datos';

  @override
  String wbrDetailOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas vencidas',
      one: '1 tarea vencida',
      zero: 'Ninguna tarea vencida',
    );
    return '$_temp0';
  }

  @override
  String wbrDetailMood(String average) {
    return 'Promedio de $average sobre 5';
  }

  @override
  String wbrDetailSleep(String average) {
    return 'Promedio de $average horas por noche';
  }

  @override
  String wbrDetailFocus(int count) {
    return '$count de los últimos 7 días';
  }

  @override
  String get wbrScoreFine => 'Bien';

  @override
  String get wbrScoreMild => 'Leve';

  @override
  String get wbrScoreStrained => 'Tenso';

  @override
  String get wbrScorePoor => 'Deficiente';

  @override
  String wbrFactorRow(String name, String detail, String state) {
    return '$name: $detail. $state.';
  }

  @override
  String wbrFactorNoData(String name) {
    return '$name: aún no hay datos, se deja fuera del total.';
  }

  @override
  String get goalsTitle => 'Metas';

  @override
  String get goalsAdd => 'Agregar meta';

  @override
  String get goalsCancel => 'Cancelar';

  @override
  String get goalsRetry => 'Intentar de nuevo';

  @override
  String get goalsOptional => 'Opcional';

  @override
  String goalsQuarterFirst(int year) {
    return '$year T1';
  }

  @override
  String goalsQuarterSecond(int year) {
    return '$year T2';
  }

  @override
  String goalsQuarterThird(int year) {
    return '$year T3';
  }

  @override
  String goalsQuarterFourth(int year) {
    return '$year T4';
  }

  @override
  String get goalsQuarterField => 'Trimestre';

  @override
  String get goalsPrevQuarter => 'Trimestre anterior';

  @override
  String get goalsNextQuarter => 'Trimestre siguiente';

  @override
  String get goalsThisQuarter => 'Este trimestre';

  @override
  String get goalsLoadErrorTitle => 'No se pudieron cargar las metas';

  @override
  String get goalsLoadError =>
      'Tus metas están a salvo. Inténtalo de nuevo en un momento.';

  @override
  String goalsEmptyTitle(String quarter) {
    return 'Aún no hay metas para $quarter';
  }

  @override
  String get goalsEmptyBody =>
      'Una meta es algo que quieres lograr este trimestre. Dale dos o tres resultados clave, que son números que puedes medir, como libros leídos o kilómetros corridos. Su progreso es el promedio de sus resultados clave, y puedes vincular las tareas, los hábitos y los proyectos que la apoyan.';

  @override
  String get goalsEmptyAction => 'Agregar una meta';

  @override
  String get goalsEmptyOthers => 'Otros trimestres tienen metas:';

  @override
  String goalsGoToQuarter(String quarter, int count) {
    return '$quarter ($count)';
  }

  @override
  String get goalsCheckInTitle => 'Revisión semanal';

  @override
  String get goalsCheckInMessage =>
      'Actualiza tus resultados clave para que el progreso de este trimestre sea honesto.';

  @override
  String get goalsCheckInDone => 'Listo por esta semana';

  @override
  String get goalsStatusActive => 'Activa';

  @override
  String get goalsStatusAchieved => 'Lograda';

  @override
  String get goalsStatusAbandoned => 'Abandonada';

  @override
  String get goalsNoKeyResults =>
      'Aún no hay resultados clave, así que no hay progreso que mostrar.';

  @override
  String get goalsNoKeyResultsHelp =>
      'Agrega un resultado clave para medir esta meta.';

  @override
  String goalsProgressLabel(String goal) {
    return 'Progreso de $goal';
  }

  @override
  String goalsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get goalsNothingLinked => 'Aún no hay nada vinculado';

  @override
  String get goalsNothingLinkedHelp =>
      'Vincula una tarea, un hábito o un proyecto que apoye esta meta.';

  @override
  String get goalsListSeparator => ',';

  @override
  String goalsCountTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    return '$_temp0';
  }

  @override
  String goalsCountHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hábitos',
      one: '1 hábito',
    );
    return '$_temp0';
  }

  @override
  String goalsCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count proyectos',
      one: '1 proyecto',
    );
    return '$_temp0';
  }

  @override
  String goalsShowKeyResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count resultados clave',
      one: 'Mostrar 1 resultado clave',
    );
    return '$_temp0';
  }

  @override
  String get goalsHideKeyResults => 'Ocultar resultados clave';

  @override
  String get goalsAddKeyResult => 'Agregar un resultado clave';

  @override
  String get goalsKeyResultsTitle => 'Resultados clave';

  @override
  String get goalsLinkedTitle => 'Trabajo vinculado';

  @override
  String goalsOpenLabel(String goal) {
    return 'Abrir $goal';
  }

  @override
  String goalsMenuLabel(String goal) {
    return 'Acciones de $goal';
  }

  @override
  String get goalsMenuOpen => 'Abrir detalles';

  @override
  String get goalsMenuEdit => 'Editar';

  @override
  String get goalsMenuAddKeyResult => 'Agregar un resultado clave';

  @override
  String get goalsMenuLink => 'Vincular una tarea, un hábito o un proyecto';

  @override
  String get goalsMenuAchieved => 'Marcar como lograda';

  @override
  String get goalsMenuAbandon => 'Abandonar';

  @override
  String get goalsMenuReopen => 'Reabrir';

  @override
  String get goalsMenuDuplicate => 'Copiar al próximo trimestre';

  @override
  String get goalsMenuDelete => 'Eliminar';

  @override
  String goalsKrValue(num current, num target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString de $targetString';
  }

  @override
  String goalsKrValueUnit(num current, num target, String unit) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString de $targetString $unit';
  }

  @override
  String goalsKrEditValue(String title, String value) {
    return '$title: $value. Cambiar el valor.';
  }

  @override
  String goalsKrLessFor(String title) {
    return 'Bajar $title';
  }

  @override
  String goalsKrMoreFor(String title) {
    return 'Subir $title';
  }

  @override
  String goalsKrProgressLabel(String title) {
    return 'Progreso de $title';
  }

  @override
  String goalsKrMenuLabel(String title) {
    return 'Acciones de $title';
  }

  @override
  String get goalsKrLess => 'Bajar el valor';

  @override
  String get goalsKrMore => 'Subir el valor';

  @override
  String get goalsKrUpdate => 'Actualizar valor';

  @override
  String goalsKrTargetLine(num target, String unit) {
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'Meta: $targetString $unit';
  }

  @override
  String get goalsFormTitleNew => 'Nueva meta';

  @override
  String get goalsFormTitleEdit => 'Editar meta';

  @override
  String get goalsFormResize => 'Cambiar tamaño del formulario de la meta';

  @override
  String get goalsFormCreate => 'Crear meta';

  @override
  String get goalsFormMoreShow => 'Más opciones';

  @override
  String get goalsFormMoreHide => 'Menos opciones';

  @override
  String get goalsFormSave => 'Guardar';

  @override
  String get goalsFieldTitle => 'Meta';

  @override
  String get goalsFieldDescription => 'Descripción';

  @override
  String get goalsDescriptionHint => 'Por qué importa esta meta';

  @override
  String get goalsFieldIcon => 'Ícono';

  @override
  String get goalsFieldColour => 'Color';

  @override
  String get goalsErrorTitleRequired => 'Ponle un título a la meta.';

  @override
  String goalsErrorTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String get goalsErrorNumber => 'Escribe un número, 0 o más.';

  @override
  String get goalsErrorTarget => 'Escribe una meta mayor que 0.';

  @override
  String get goalsKrFormTitleNew => 'Nuevo resultado clave';

  @override
  String get goalsKrFormTitleEdit => 'Editar resultado clave';

  @override
  String get goalsKrFormResize =>
      'Cambiar tamaño de la hoja del resultado clave';

  @override
  String get goalsKrAdd => 'Agregar resultado clave';

  @override
  String get goalsKrFieldTitle => 'Resultado clave';

  @override
  String get goalsKrTitleHint => 'Por ejemplo, libros terminados';

  @override
  String get goalsKrFieldCurrent => 'Valor actual';

  @override
  String get goalsKrFieldTarget => 'Valor meta';

  @override
  String get goalsKrFieldUnit => 'Unidad';

  @override
  String get goalsKrUnitHint => 'Por ejemplo, libros';

  @override
  String get goalsLinkTitle => 'Vincular a esta meta';

  @override
  String get goalsLinkResize => 'Cambiar tamaño de la hoja de vínculos';

  @override
  String get goalsLinkType => 'Qué vincular';

  @override
  String get goalsLinkTask => 'Tarea';

  @override
  String get goalsLinkHabit => 'Hábito';

  @override
  String get goalsLinkProject => 'Proyecto';

  @override
  String get goalsLinkSearch => 'Buscar por nombre';

  @override
  String get goalsLinkSearchClear => 'Borrar la búsqueda';

  @override
  String get goalsLinkTypeToSearch =>
      'Escribe parte del título de una tarea para encontrarla.';

  @override
  String get goalsLinkNone =>
      'No hay nada que vincular aquí. Todo lo que coincide ya está vinculado.';

  @override
  String get goalsLinkErrorTitle => 'No se pudo cargar la lista';

  @override
  String get goalsLinkError => 'Inténtalo de nuevo en un momento.';

  @override
  String goalsLinkAction(String name) {
    return 'Vincular $name';
  }

  @override
  String goalsUnlinkAction(String name) {
    return 'Desvincular $name';
  }

  @override
  String goalsLinkDone(String name) {
    return '$name (hecho)';
  }

  @override
  String get goalsDetailTitle => 'Meta';

  @override
  String get goalsDetailResize => 'Cambiar tamaño del panel de la meta';

  @override
  String get goalsDetailErrorTitle => 'No se pudo cargar la meta';

  @override
  String get goalsDetailGone => 'Esta meta ya no existe.';

  @override
  String goalsDeleteTitle(String goal) {
    return '¿Eliminar $goal?';
  }

  @override
  String get goalsDeleteMessage =>
      'Se eliminan la meta y lo que le pertenece. Puedes deshacerlo justo después.';

  @override
  String get goalsDeleteConfirm => 'Eliminar meta';

  @override
  String get goalsDeleteKeyResults => 'Resultados clave';

  @override
  String get goalsDeleteLinks => 'Vínculos';

  @override
  String goalsToastAchieved(String goal) {
    return '$goal marcada como lograda';
  }

  @override
  String goalsToastAbandoned(String goal) {
    return '$goal abandonada';
  }

  @override
  String goalsToastReopened(String goal) {
    return '$goal reabierta';
  }

  @override
  String goalsToastDuplicated(String goal, String quarter) {
    return '$goal copiada a $quarter';
  }

  @override
  String goalsToastDeleted(String goal) {
    return '$goal eliminada';
  }

  @override
  String goalsToastKeyResultDeleted(String title) {
    return '$title eliminado';
  }

  @override
  String goalsToastUnlinked(String name) {
    return '$name desvinculado';
  }

  @override
  String get milesTitle => 'Hitos';

  @override
  String get milesAdd => 'Agregar hito';

  @override
  String get milesAllLink => 'Todos los hitos';

  @override
  String get milesCancel => 'Cancelar';

  @override
  String get milesRetry => 'Intentar de nuevo';

  @override
  String get milesOptional => 'Opcional';

  @override
  String get milesEmpty => 'No hay hitos en este proyecto';

  @override
  String get milesLoadErrorTitle => 'No se pudieron cargar los hitos';

  @override
  String get milesLoadError =>
      'Tus hitos están a salvo. Inténtalo de nuevo en un momento.';

  @override
  String get milesStateUpcoming => 'Próximo';

  @override
  String get milesStateInProgress => 'En curso';

  @override
  String get milesStateCompleted => 'Completado';

  @override
  String get milesStateMissed => 'Incumplido';

  @override
  String get milesDueNone => 'Sin fecha de vencimiento';

  @override
  String milesDueToday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Vence hoy, $dateString';
  }

  @override
  String milesDueFuture(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'en $days días',
      one: 'en 1 día',
    );
    return 'Vence el $dateString, $_temp0';
  }

  @override
  String milesDueOverdue(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días de atraso',
      one: '1 día de atraso',
    );
    return 'Vencía el $dateString, $_temp0';
  }

  @override
  String milesTimelineDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String milesTasksDone(int done, int total) {
    return '$done de $total tareas hechas';
  }

  @override
  String get milesNoTasks => 'Aún no hay tareas vinculadas';

  @override
  String milesProgressLabel(String name) {
    return 'Progreso de tareas de $name';
  }

  @override
  String milesCompleteLabel(String name) {
    return 'Completar $name';
  }

  @override
  String milesReopenLabel(String name) {
    return 'Reabrir $name';
  }

  @override
  String milesMenuLabel(String name) {
    return 'Acciones de $name';
  }

  @override
  String get milesMenuEdit => 'Editar';

  @override
  String get milesMenuTasks => 'Vincular tareas';

  @override
  String get milesMenuMoveUp => 'Subir';

  @override
  String get milesMenuMoveDown => 'Bajar';

  @override
  String get milesMenuDelete => 'Eliminar';

  @override
  String get milesFormTitleNew => 'Nuevo hito';

  @override
  String get milesFormTitleEdit => 'Editar hito';

  @override
  String get milesFormResize => 'Cambiar tamaño del formulario del hito';

  @override
  String get milesFormCreate => 'Crear hito';

  @override
  String get milesFormSave => 'Guardar';

  @override
  String get milesFieldName => 'Nombre';

  @override
  String get milesFieldDescription => 'Descripción';

  @override
  String get milesFieldDue => 'Fecha de vencimiento';

  @override
  String get milesDueHint => 'Sin fecha';

  @override
  String get milesErrorNameRequired => 'Ponle un nombre al hito.';

  @override
  String milesErrorTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String milesTasksTitle(String name) {
    return 'Tareas de $name';
  }

  @override
  String get milesTasksResize => 'Cambiar tamaño del panel de tareas';

  @override
  String get milesTasksHelp =>
      'Vincula las tareas que cierran este hito. Su progreso es cuántas de ellas están hechas.';

  @override
  String get milesTasksEmpty =>
      'Este proyecto aún no tiene tareas que vincular.';

  @override
  String get milesTasksErrorTitle => 'No se pudieron cargar las tareas';

  @override
  String milesTaskElsewhere(String name) {
    return 'Vinculada a $name';
  }

  @override
  String milesLinkTask(String title) {
    return 'Vincular $title';
  }

  @override
  String milesUnlinkTask(String title) {
    return 'Desvincular $title';
  }

  @override
  String milesDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get milesDeleteMessage =>
      'Se elimina el hito. Sus tareas se conservan y se desvinculan de él. Puedes deshacerlo justo después.';

  @override
  String get milesDeleteConfirm => 'Eliminar hito';

  @override
  String get milesDeleteTasks =>
      'Tareas vinculadas, conservadas y desvinculadas';

  @override
  String milesToastCompleted(String name) {
    return '$name completado';
  }

  @override
  String milesToastReopened(String name) {
    return '$name reabierto';
  }

  @override
  String milesToastDeleted(String name) {
    return '$name eliminado';
  }

  @override
  String get milesOverviewTitle => 'Hitos';

  @override
  String get milesProjectsLink => 'Proyectos';

  @override
  String get milesOverviewEmptyTitle => 'Aún no hay hitos';

  @override
  String get milesOverviewEmptyBody =>
      'Un hito es un punto de control con fecha dentro de un proyecto. Agrega uno desde la página de un proyecto y aparecerá aquí con los demás.';

  @override
  String get milesGroupMissed => 'Incumplidos';

  @override
  String get milesGroupOpen => 'Próximos';

  @override
  String get milesGroupCompleted => 'Completados';

  @override
  String get reviewTitle => 'Revisión semanal';

  @override
  String get reviewSubtitle =>
      'Haz una pausa. Haz un balance. Planea la semana que viene.';

  @override
  String get reviewOpenRituals => 'Rituales diarios';

  @override
  String get reviewPastShow => 'Revisiones anteriores';

  @override
  String get reviewPastHide => 'Ocultar revisiones anteriores';

  @override
  String get reviewPrevWeek => 'Semana anterior';

  @override
  String get reviewNextWeek => 'Semana siguiente';

  @override
  String get reviewThisWeek => 'Esta semana';

  @override
  String reviewWeekLabel(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString a $endString';
  }

  @override
  String get reviewStatusDraft => 'Borrador';

  @override
  String reviewStatusDone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Completada el $dateString';
  }

  @override
  String get reviewComplete => 'Completar revisión';

  @override
  String get reviewCompletedToast => 'Revisión guardada.';

  @override
  String get reviewDiscard => 'Descartar borrador';

  @override
  String get reviewDiscardTitle => '¿Descartar este borrador?';

  @override
  String get reviewDiscardBody =>
      'Esto elimina lo que escribiste para la revisión de esta semana. El resumen de arriba se queda.';

  @override
  String get reviewDiscardConfirm => 'Descartar borrador';

  @override
  String get reviewDiscardKeep => 'Conservar borrador';

  @override
  String get reviewDraftPending => 'Se guardará en un momento';

  @override
  String get reviewDraftSaving => 'Guardando';

  @override
  String get reviewDraftSaved => 'Guardado';

  @override
  String get reviewDraftFailed => 'Aún no se guardó. Tu texto sigue aquí.';

  @override
  String get reviewDraftRetry => 'Intentar guardar de nuevo';

  @override
  String get reviewSectionError => 'No se pudo cargar esta sección';

  @override
  String get reviewSectionErrorBody =>
      'El resto de la revisión no se ve afectado. Inténtalo de nuevo en un momento.';

  @override
  String get reviewSectionRetry => 'Intentar de nuevo';

  @override
  String get reviewRowError => 'No se pudieron cargar tus notas de esta semana';

  @override
  String get reviewNotTracked => 'Sin seguimiento';

  @override
  String reviewPercent(int percent) {
    return '$percent%';
  }

  @override
  String reviewChange(String direction, int value) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'up': '$value% más que la semana pasada',
        'down': '$value% menos que la semana pasada',
        'other': 'Igual que la semana pasada',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewChangePoints(String direction, int value) {
    String _temp0 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value puntos',
      one: '1 punto',
    );
    String _temp1 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value puntos',
      one: '1 punto',
    );
    String _temp2 = intl.Intl.selectLogic(
      direction,
      {
        'up': '$_temp0 más que la semana pasada',
        'down': '$_temp1 menos que la semana pasada',
        'other': 'Igual que la semana pasada',
      },
    );
    return '$_temp2';
  }

  @override
  String get reviewGlanceTitle => 'La semana de un vistazo';

  @override
  String get reviewGlanceCompleted => 'Tareas completadas';

  @override
  String get reviewGlanceSlipped => 'Siguen abiertas de esta semana';

  @override
  String get reviewGlanceQuiet =>
      'Una semana tranquila: no se completó nada y no queda abierto nada con fecha de esta semana.';

  @override
  String get reviewHabitsFocusTitle => 'Hábitos y enfoque';

  @override
  String get reviewHabitRate => 'Constancia de hábitos';

  @override
  String reviewHabitDays(int done, int eligible) {
    return '$done de $eligible días';
  }

  @override
  String get reviewHabitNotStarted =>
      'Todavía no ha contado ningún día de hábitos.';

  @override
  String get reviewNoHabits => 'Aún no hay hábitos.';

  @override
  String get reviewFocusTime => 'Tiempo de enfoque';

  @override
  String get reviewWellnessTitle => 'Ánimo y sueño';

  @override
  String get reviewWellnessEmpty =>
      'Esta semana no se registró ánimo ni sueño.';

  @override
  String get reviewMoodAverage => 'Ánimo promedio';

  @override
  String reviewMoodValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
            locale: localeName, decimalDigits: 1);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString de 5';
  }

  @override
  String reviewMoodChange(String direction, double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
            locale: localeName, decimalDigits: 1);
    final String valueString = valueNumberFormat.format(value);

    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'up': '$valueString más que la semana pasada',
        'down': '$valueString menos que la semana pasada',
        'other': 'Igual que la semana pasada',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días registrados',
      one: '1 día registrado',
    );
    return '$_temp0';
  }

  @override
  String get reviewSleepAverage => 'Sueño promedio';

  @override
  String reviewNightsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noches registradas',
      one: '1 noche registrada',
    );
    return '$_temp0';
  }

  @override
  String get reviewGoalsTitle => 'Metas de este trimestre';

  @override
  String get reviewGoalsEmpty => 'No hay metas definidas para este trimestre.';

  @override
  String get reviewGoalAchieved => 'Lograda';

  @override
  String get reviewGoalNoKeyResults => 'Aún no hay resultados clave';

  @override
  String get reviewWinsTitle => 'Lo que se hizo';

  @override
  String get reviewWinsSubtitle => 'Tareas completadas esta semana.';

  @override
  String get reviewWinsEmpty => 'No se completó nada esta semana.';

  @override
  String reviewMore(int count) {
    return 'y $count más';
  }

  @override
  String get reviewGapsTitle => 'Lo que se quedó pendiente';

  @override
  String get reviewGapsSubtitle =>
      'Tareas abiertas con fecha de esta semana o anterior.';

  @override
  String get reviewGapsEmpty =>
      'No quedó nada pendiente. Todas las tareas con fecha de esta semana o anterior están hechas.';

  @override
  String reviewTaskDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String reviewCarryHint(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Las tareas elegidas pasan al $dateString.';
  }

  @override
  String get reviewCarrySelectAll => 'Seleccionar todas';

  @override
  String reviewCarryAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pasar $count tareas al futuro',
      one: 'Pasar 1 tarea al futuro',
      zero: 'Pasar al futuro',
    );
    return '$_temp0';
  }

  @override
  String get reviewCarryDisabled => 'Primero elige al menos una tarea.';

  @override
  String reviewCarryToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se movieron $count tareas al $dateString.',
      one: 'Se movió 1 tarea al $dateString.',
    );
    return '$_temp0';
  }

  @override
  String reviewCarryToastSkipped(int moved, DateTime date, int skipped) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      moved,
      locale: localeName,
      other: 'Se movieron $moved tareas al $dateString.',
      one: 'Se movió 1 tarea al $dateString.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped ya estaban cerradas.',
      one: '1 ya estaba cerrada.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String get reviewCarryNothing =>
      'Esas tareas ya estaban cerradas, así que no se movió nada.';

  @override
  String get reviewReflectionTitle => 'Reflexión';

  @override
  String get reviewReflectionSubtitle =>
      'Qué salió bien, qué no, qué aprendiste.';

  @override
  String get reviewReflectionLabel => 'Reflexión de la semana';

  @override
  String get reviewReflectionHint => 'Escribe tanto o tan poco como quieras.';

  @override
  String get reviewPrioritiesTitle => 'Prioridades de la próxima semana';

  @override
  String get reviewPrioritiesSubtitle => 'Hasta tres cosas que más importan.';

  @override
  String get reviewPrioritiesEmpty => 'Aún no hay prioridades.';

  @override
  String get reviewPrioritiesFull =>
      'Tres prioridades es el límite. Quita una para agregar otra.';

  @override
  String get reviewPriorityField => 'Nueva prioridad';

  @override
  String get reviewPriorityHint =>
      '¿Qué es lo más importante la próxima semana?';

  @override
  String get reviewPriorityAdd => 'Agregar prioridad';

  @override
  String get reviewPriorityPick => 'Elegir de las tareas';

  @override
  String reviewPriorityRemove(String text) {
    return 'Quitar prioridad: $text';
  }

  @override
  String get reviewPickTasksTitle => 'Elegir tareas';

  @override
  String get reviewPickTasksEmpty =>
      'No hay tareas abiertas con fecha hasta la próxima semana.';

  @override
  String get reviewPastTitle => 'Revisiones anteriores';

  @override
  String get reviewPastEmpty => 'Aún no hay revisiones completadas.';

  @override
  String get reviewPastOpen => 'Abrir';

  @override
  String get ritualTitle => 'Ritual diario';

  @override
  String get ritualTagline =>
      'Un comienzo más tranquilo. Un día con más intención.';

  @override
  String get ritualSelectorLabel => 'Elige un ritual';

  @override
  String get ritualSegmentMorning => 'Mañana';

  @override
  String get ritualSegmentEvening => 'Noche';

  @override
  String get ritualSegmentWeekly => 'Semanal';

  @override
  String ritualSegmentDone(String name) {
    return '$name, hecho';
  }

  @override
  String get ritualOpenReview => 'Abrir la revisión semanal';

  @override
  String get ritualBack => 'Atrás';

  @override
  String get ritualContinue => 'Continuar';

  @override
  String get ritualSkip => 'Omitir por ahora';

  @override
  String get ritualClose => 'Guardar y cerrar';

  @override
  String get ritualDiscard => 'Descartar borrador';

  @override
  String get ritualDiscardTitle => '¿Descartar este borrador?';

  @override
  String get ritualDiscardBody =>
      'Esto elimina lo que escribiste en este ritual. Las tareas que ya moviste se quedan donde están.';

  @override
  String get ritualDiscardConfirm => 'Descartar borrador';

  @override
  String get ritualDiscardKeep => 'Conservar borrador';

  @override
  String ritualStepOf(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String ritualRailStep(int number, String title) {
    return 'Paso $number: $title';
  }

  @override
  String get ritualStepDegraded =>
      'Este paso no pudo cargar sus tareas. Aún puedes escribirlo a mano.';

  @override
  String get ritualLoadErrorTitle => 'No se pudo cargar este ritual';

  @override
  String get ritualLoadErrorBody =>
      'No se pierde nada de lo que escribiste. Inténtalo de nuevo en un momento.';

  @override
  String get ritualRetry => 'Intentar de nuevo';

  @override
  String get ritualExplainerStart => 'Empezar';

  @override
  String get ritualDoneBody => 'Listo. Esto es lo que escribiste.';

  @override
  String get ritualEdit => 'Editar respuestas';

  @override
  String get ritualNothingYet => 'Aún no has escrito nada.';

  @override
  String ritualMore(int count) {
    return 'y $count más';
  }

  @override
  String ritualTasksGone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas ya no existen',
      one: '1 tarea ya no existe',
    );
    return '$_temp0';
  }

  @override
  String get ritualSelectAll => 'Seleccionar todas';

  @override
  String get ritualMorningTitle => 'Ritual de la mañana';

  @override
  String get ritualMorningSubtitle => 'Define tu intención. Crea impulso.';

  @override
  String get ritualMorningExplainer =>
      'Un plan corto para el día en cuatro pasos: mira atrás, a ayer, elige las tres cosas que más importan, define una intención y empieza. Tus respuestas se guardan mientras avanzas, así que puedes salir y volver.';

  @override
  String get ritualMorningFinish => 'Comenzar mi día';

  @override
  String get ritualMorningStep1 => 'Ayer';

  @override
  String get ritualMorningStep1Hint => 'Qué se hizo y qué quedó pendiente.';

  @override
  String get ritualMorningStep2 => 'Top 3';

  @override
  String get ritualMorningStep2Hint => '¿Qué es lo más importante hoy?';

  @override
  String get ritualMorningStep3 => 'Intención';

  @override
  String get ritualMorningStep3Hint => '¿Cómo quieres presentarte hoy?';

  @override
  String get ritualMorningStep4 => 'Comenzar';

  @override
  String get ritualMorningStep4Hint => 'Revísalo y empieza el día.';

  @override
  String get ritualYesterdayEmpty =>
      'Ayer no se completó ni quedó abierta ninguna tarea.';

  @override
  String ritualYesterdayDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas completadas',
      one: '1 tarea completada',
    );
    return '$_temp0';
  }

  @override
  String ritualYesterdayOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas quedaron abiertas',
      one: '1 tarea quedó abierta',
    );
    return '$_temp0';
  }

  @override
  String get ritualYesterdayNoteLabel => 'Una línea sobre ayer';

  @override
  String get ritualYesterdayNoteHint =>
      'Opcional. Algo que valga la pena llevar a hoy.';

  @override
  String get ritualTopEmpty => 'Aún no has elegido tareas.';

  @override
  String get ritualTopPick => 'Elegir tareas';

  @override
  String get ritualTopNoCandidates =>
      'No hay tareas abiertas que venzan hoy o antes. Escribe mejor lo que más importa.';

  @override
  String ritualTopRemove(String title) {
    return 'Quitar del Top 3: $title';
  }

  @override
  String get ritualTypedTopLabel => 'Lo más importante hoy';

  @override
  String get ritualTypedTopHint => 'Escribe hasta tres cosas.';

  @override
  String get ritualIntentionLabel => 'Intención del día';

  @override
  String get ritualIntentionHint => 'Hoy voy a...';

  @override
  String get ritualMorningSummaryTasks => 'Top 3 de hoy';

  @override
  String get ritualMorningSummaryTyped => 'También en la lista';

  @override
  String get ritualMorningSummaryIntention => 'Intención';

  @override
  String get ritualMorningSummaryYesterday => 'Sobre ayer';

  @override
  String get ritualEveningTitle => 'Ritual de la noche';

  @override
  String get ritualEveningSubtitle => 'Cierra el día con claridad.';

  @override
  String get ritualEveningExplainer =>
      'Un repaso corto en cuatro pasos: nombra lo que salió bien, decide qué hacer con lo que quedó sin terminar, reflexiona y termina. Tus respuestas se guardan mientras avanzas, así que puedes salir y volver.';

  @override
  String get ritualEveningFinish => 'Terminar el día';

  @override
  String get ritualEveningStep1 => 'Logros';

  @override
  String get ritualEveningStep1Hint => '¿Qué salió bien hoy?';

  @override
  String get ritualEveningStep2 => 'Sin terminar';

  @override
  String get ritualEveningStep2Hint => 'Sé honesto y decide qué pasa después.';

  @override
  String get ritualEveningStep3 => 'Reflexión';

  @override
  String get ritualEveningStep3Hint => '¿Qué aprendiste hoy?';

  @override
  String get ritualEveningStep4 => 'Listo';

  @override
  String get ritualEveningStep4Hint => 'Revísalo y cierra el día.';

  @override
  String get ritualWinsEmpty => 'Hoy no se completó ninguna tarea.';

  @override
  String ritualWinsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas completadas hoy',
      one: '1 tarea completada hoy',
    );
    return '$_temp0';
  }

  @override
  String get ritualWinsLabel => 'Tus propios logros';

  @override
  String get ritualWinsHint =>
      'Opcional. Cualquier cosa que haya salido bien, hecha o no.';

  @override
  String get ritualUnfinishedEmpty => 'No queda nada abierto para hoy.';

  @override
  String ritualMoveAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mover $count tareas a mañana',
      one: 'Mover 1 tarea a mañana',
      zero: 'Mover a mañana',
    );
    return '$_temp0';
  }

  @override
  String get ritualMoveDisabled => 'Primero elige al menos una tarea.';

  @override
  String ritualMovedToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se movieron $count tareas al $dateString.',
      one: 'Se movió 1 tarea al $dateString.',
    );
    return '$_temp0';
  }

  @override
  String ritualMovedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas movidas a mañana',
      one: '1 tarea movida a mañana',
    );
    return '$_temp0';
  }

  @override
  String get ritualLeftOverLabel => 'Cualquier otra cosa que sobró';

  @override
  String get ritualLeftOverHint => 'Opcional. Una nota para mañana.';

  @override
  String get ritualReflectionLabel => 'Reflexión del día';

  @override
  String get ritualReflectionHint => 'Escribe tanto o tan poco como quieras.';

  @override
  String get ritualEveningSummaryMoved => 'Movidas a mañana';

  @override
  String get ritualEveningSummaryWins => 'Logros';

  @override
  String get ritualEveningSummaryLeftOver => 'Lo que sobró';

  @override
  String get ritualEveningSummaryReflection => 'Reflexión';

  @override
  String get ritualWeeklyTitle => 'Ritual semanal';

  @override
  String get ritualWeeklySubtitle =>
      'Aléjate para ver el panorama. Realinéate.';

  @override
  String get ritualWeeklyExplainer =>
      'La revisión semanal en cinco pasos: mira cómo fue la semana, ocúpate de lo que quedó pendiente, reflexiona, elige las prioridades de la próxima semana y termina. Es la misma revisión de la pantalla Revisión semanal, así que puedes continuarla allí.';

  @override
  String get ritualWeeklyFinish => 'Terminar la revisión';

  @override
  String get ritualWeeklyStep1 => 'Resumen';

  @override
  String get ritualWeeklyStep1Hint => 'Cómo fue la semana.';

  @override
  String get ritualWeeklyStep2 => 'Pendientes';

  @override
  String get ritualWeeklyStep2Hint =>
      'Qué quedó atrás y qué pasar a la siguiente semana.';

  @override
  String get ritualWeeklyStep3 => 'Reflexión';

  @override
  String get ritualWeeklyStep3Hint => 'Lo que hiciste y lo que aprendiste.';

  @override
  String get ritualWeeklyStep4 => 'Prioridades';

  @override
  String get ritualWeeklyStep4Hint =>
      'Lo más importante la próxima semana y tus metas.';

  @override
  String get ritualWeeklyStep5 => 'Listo';

  @override
  String get ritualWeeklyStep5Hint => 'Revísalo y completa la revisión.';

  @override
  String get ritualWeeklyDoneBody =>
      'La revisión de esta semana está completa.';

  @override
  String get ritualWeeklyCarried => 'Pasadas a la siguiente semana';

  @override
  String ritualWeeklyCarriedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas pasadas a la próxima semana',
      one: '1 tarea pasada a la próxima semana',
    );
    return '$_temp0';
  }

  @override
  String get ritualTodayTitle => 'Rituales';

  @override
  String get ritualTodayMorning => 'Iniciar el ritual de la mañana';

  @override
  String get ritualTodayMorningResume => 'Retomar el ritual de la mañana';

  @override
  String get ritualTodayMorningDone => 'Ritual de la mañana hecho';

  @override
  String get ritualTodayEvening => 'Iniciar el ritual de la noche';

  @override
  String get ritualTodayEveningResume => 'Retomar el ritual de la noche';

  @override
  String get ritualTodayEveningDone => 'Ritual de la noche hecho';

  @override
  String get ritualTodayWeekly => 'Revisión semanal';

  @override
  String get ritualTodayWeeklyResume => 'Retomar la revisión semanal';

  @override
  String get ritualTodayWeeklyDone => 'Revisión semanal hecha';

  @override
  String get fgsChannelName => 'Sesión de enfoque';

  @override
  String get fgsChannelDescription =>
      'Muestra el temporizador de enfoque en curso mientras TaskFlow está en segundo plano.';

  @override
  String get fgsBodyFree => 'Sesión libre';

  @override
  String fgsTitlePaused(String phase) {
    return '$phase, en pausa';
  }

  @override
  String fgsBodyPaused(String time) {
    return 'Quedan $time';
  }

  @override
  String get fgsEnd => 'Terminar sesión';

  @override
  String get notesTitle => 'Notas';

  @override
  String get notesNew => 'Nueva nota';

  @override
  String get notesReadingLink => 'Lista de lectura';

  @override
  String notesCountTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return '$_temp0';
  }

  @override
  String get notesRetry => 'Intentar de nuevo';

  @override
  String get notesUntitled => 'Nota sin título';

  @override
  String get notesNoExcerpt => 'Aún no hay texto';

  @override
  String get notesSearchHint => 'Buscar notas';

  @override
  String get notesSearchLabel => 'Buscar notas por título y texto';

  @override
  String get notesSearchClear => 'Borrar búsqueda';

  @override
  String get notesTagFilterLabel => 'Filtrar por etiqueta';

  @override
  String get notesTagAll => 'Todas las etiquetas';

  @override
  String get notesSortLabel => 'Ordenar notas';

  @override
  String get notesSortUpdated => 'Última edición';

  @override
  String get notesSortCreated => 'Fecha de creación';

  @override
  String get notesSortTitle => 'Título';

  @override
  String get notesLayoutGrid => 'Mostrar como tarjetas';

  @override
  String get notesLayoutList => 'Mostrar como lista';

  @override
  String get notesPlaceAll => 'Todas las notas';

  @override
  String get notesPlacePinned => 'Fijadas';

  @override
  String get notesPlaceUnfiled => 'Sin carpeta';

  @override
  String get notesFoldersTitle => 'Carpetas';

  @override
  String get notesFoldersResize => 'Cambiar tamaño del panel de carpetas';

  @override
  String get notesFoldersEmpty =>
      'Aún no hay carpetas. Las notas están en el nivel superior hasta que crees una.';

  @override
  String get notesFoldersLoadError => 'No se pudieron cargar las carpetas.';

  @override
  String get notesFolderNew => 'Nueva carpeta';

  @override
  String get notesFolderNewSub => 'Nueva subcarpeta';

  @override
  String get notesFolderRename => 'Renombrar o cambiar de color';

  @override
  String get notesFolderMove => 'Mover carpeta';

  @override
  String get notesFolderMoveUp => 'Subir';

  @override
  String get notesFolderMoveDown => 'Bajar';

  @override
  String get notesFolderDelete => 'Eliminar carpeta';

  @override
  String get notesFolderTopLevel => 'Nivel superior';

  @override
  String get notesFolderCollapseAll => 'Contraer todas las carpetas';

  @override
  String get notesFolderExpandAll => 'Expandir todas las carpetas';

  @override
  String notesFolderExpand(String name) {
    return 'Expandir $name';
  }

  @override
  String notesFolderCollapse(String name) {
    return 'Contraer $name';
  }

  @override
  String notesFolderMenuLabel(String name) {
    return 'Acciones de la carpeta $name';
  }

  @override
  String notesFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return '$_temp0';
  }

  @override
  String get notesFolderCycle =>
      'Una carpeta no puede ir dentro de sí misma ni de una de sus propias subcarpetas.';

  @override
  String get notesFolderFormTitleNew => 'Nueva carpeta';

  @override
  String get notesFolderFormTitleEdit => 'Editar carpeta';

  @override
  String notesFolderFormInside(String name) {
    return 'Dentro de $name';
  }

  @override
  String get notesFolderNameField => 'Nombre de la carpeta';

  @override
  String get notesFolderNameRequired => 'Ponle un nombre a la carpeta.';

  @override
  String notesFolderNameTooLong(int max) {
    return 'Usa un nombre de $max caracteres o menos.';
  }

  @override
  String get notesFolderColourField => 'Color';

  @override
  String get notesFolderCreate => 'Crear carpeta';

  @override
  String get notesFormCancel => 'Cancelar';

  @override
  String get notesFormSave => 'Guardar';

  @override
  String notesFolderDeleteTitle(String name) {
    return '¿Eliminar la carpeta $name?';
  }

  @override
  String get notesFolderDeleteBody =>
      'Solo se elimina la carpeta. Sus notas pasan al nivel superior y sus subcarpetas suben un nivel. No se elimina ninguna nota.';

  @override
  String get notesFolderDeleteNotesMoved => 'Notas movidas al nivel superior';

  @override
  String get notesFolderDeleteFoldersMoved => 'Subcarpetas subidas un nivel';

  @override
  String get notesFolderDeleteConfirm => 'Eliminar carpeta';

  @override
  String get notesFolderDeleteKeep => 'Conservar carpeta';

  @override
  String notesFolderDeletedToast(String name) {
    return 'Carpeta $name eliminada. Sus notas están en el nivel superior.';
  }

  @override
  String get notesPickerSearch => 'Buscar carpetas';

  @override
  String get notesPickerSearchLabel => 'Buscar carpetas por nombre';

  @override
  String get notesPickerNoResults => 'Ninguna carpeta tiene ese nombre.';

  @override
  String get notesPickerEmpty => 'Aún no hay carpetas.';

  @override
  String get notesPickerDone => 'Listo';

  @override
  String notesRowEdited(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Editada el $dateString';
  }

  @override
  String notesRowWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count palabras',
      one: '1 palabra',
    );
    return '$_temp0';
  }

  @override
  String notesRowLinkedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas vinculadas',
      one: '1 tarea vinculada',
    );
    return '$_temp0';
  }

  @override
  String notesRowMoreTags(int count) {
    return '+$count';
  }

  @override
  String get notesPinnedMark => 'Fijada';

  @override
  String notesMenuLabel(String name) {
    return 'Acciones de $name';
  }

  @override
  String get notesActionOpen => 'Abrir';

  @override
  String get notesActionPin => 'Fijar';

  @override
  String get notesActionUnpin => 'Desfijar';

  @override
  String get notesActionDuplicate => 'Duplicar';

  @override
  String get notesActionMove => 'Mover a una carpeta';

  @override
  String get notesActionDelete => 'Eliminar';

  @override
  String notesDuplicateTitle(String title) {
    return '$title (copia)';
  }

  @override
  String notesMovedToast(String folder) {
    return 'Movida a $folder.';
  }

  @override
  String notesDeleteTitle(String title) {
    return '¿Eliminar $title?';
  }

  @override
  String get notesDeleteBody =>
      'La nota sale de tus notas junto con sus versiones guardadas, etiquetas y vínculos a tareas. Puedes deshacerlo justo después.';

  @override
  String get notesDeleteVersions => 'Versiones guardadas';

  @override
  String get notesDeleteConfirm => 'Eliminar nota';

  @override
  String get notesDeleteKeep => 'Conservar nota';

  @override
  String get notesDeletedToast => 'Nota eliminada.';

  @override
  String get notesEmptyTitle => 'Aún no hay notas';

  @override
  String get notesEmptyBody =>
      'Las notas guardan textos más largos: apuntes de reuniones, planes, cosas que vale la pena recordar. Cada nota conserva su propio historial guardado.';

  @override
  String get notesEmptyAction => 'Escribe tu primera nota';

  @override
  String get notesEmptyPlaceTitle => 'Aún no hay nada aquí';

  @override
  String get notesEmptyPlaceBody =>
      'Tienes notas, pero ninguna en este lugar. Mueve una nota aquí desde su menú o empieza una nueva.';

  @override
  String get notesEmptyPlaceAction => 'Nueva nota aquí';

  @override
  String get notesEmptyPinnedTitle => 'No hay notas fijadas';

  @override
  String get notesEmptyPinnedBody =>
      'Fija una nota desde su menú para mantenerla arriba en la lista.';

  @override
  String get notesNoResultsTitle => 'Ninguna nota coincide';

  @override
  String notesNoResultsQuery(String query) {
    return 'Aquí nada coincide con $query.';
  }

  @override
  String get notesNoResultsTag => 'Ninguna nota de aquí tiene esa etiqueta.';

  @override
  String notesNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los filtros ocultan $count notas',
      one: 'Los filtros ocultan 1 nota',
    );
    return '$_temp0';
  }

  @override
  String get notesClearFilters => 'Borrar búsqueda y etiqueta';

  @override
  String get notesLoadErrorTitle => 'No se pudieron cargar las notas';

  @override
  String get notesLoadError => 'Tus notas no se cargaron. No se perdió nada.';

  @override
  String get notesPaneEmpty => 'Selecciona una nota para leerla aquí.';

  @override
  String get notesPaneGone => 'Esta nota ya no existe.';

  @override
  String get neditTitleLabel => 'Título de la nota';

  @override
  String get neditTitleHint => 'Título';

  @override
  String get neditBodyLabel => 'Texto de la nota';

  @override
  String get neditBodyHint => 'Empieza a escribir';

  @override
  String get neditLoadErrorTitle => 'No se pudo abrir esta nota';

  @override
  String get neditLoadError => 'Esta nota no se cargó. No se cambió nada.';

  @override
  String get neditChipSaving => 'Guardando';

  @override
  String get neditChipDirty => 'Cambios sin guardar';

  @override
  String get neditChipSaved => 'Guardado';

  @override
  String neditChipSavedAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Guardado $timeString';
  }

  @override
  String get neditChipFailed => 'No guardado. Inténtalo de nuevo';

  @override
  String get neditSaveFailed =>
      'No se pudieron guardar tus últimos cambios. Tu texto sigue aquí y no se perdió nada.';

  @override
  String get neditSaveRejected =>
      'Esta nota ya no se puede guardar. Tu texto sigue aquí; cópialo antes de salir.';

  @override
  String get neditRetry => 'Intentar de nuevo';

  @override
  String get neditDeletedElsewhere =>
      'Esta nota se eliminó en otro dispositivo. Tu texto sigue aquí.';

  @override
  String get neditConflict =>
      'Otro dispositivo cambió esta nota al mismo tiempo. Su texto se guardó aparte y se puede restaurar.';

  @override
  String get neditConflictOpen => 'Ver versiones guardadas';

  @override
  String get neditLeaveTitle => 'Esta nota no está guardada';

  @override
  String get neditLeaveMessage =>
      'No se pudieron guardar los últimos cambios. Si sales ahora, se pierden; o intenta guardar de nuevo.';

  @override
  String get neditLeaveDiscard => 'Salir sin guardar';

  @override
  String get neditToolbar => 'Formato';

  @override
  String get neditBold => 'Negrita';

  @override
  String get neditItalic => 'Cursiva';

  @override
  String get neditHeading1 => 'Título grande';

  @override
  String get neditHeading2 => 'Título pequeño';

  @override
  String get neditBullets => 'Lista con viñetas';

  @override
  String get neditNumbers => 'Lista numerada';

  @override
  String get neditChecklist => 'Lista de verificación';

  @override
  String get neditQuote => 'Cita';

  @override
  String get neditCode => 'Bloque de código';

  @override
  String get neditDivider => 'Separador';

  @override
  String get neditLink => 'Enlace';

  @override
  String get neditInsertNote => 'Vincular una nota';

  @override
  String get neditInsertTask => 'Vincular una tarea';

  @override
  String get neditUndo => 'Deshacer escritura';

  @override
  String get neditRedo => 'Rehacer escritura';

  @override
  String get neditLinkTitle => 'Agregar un enlace';

  @override
  String get neditLinkField => 'Dirección web';

  @override
  String get neditLinkApply => 'Aplicar enlace';

  @override
  String get neditLinkRemove => 'Quitar enlace';

  @override
  String get neditPickerTitleNote => 'Vincular una nota';

  @override
  String get neditPickerTitleTask => 'Vincular una tarea';

  @override
  String get neditPickerSearch => 'Buscar por título';

  @override
  String get neditPickerNone => 'No se encontró nada.';

  @override
  String get neditPickerTypeTask => 'Escribe para encontrar una tarea.';

  @override
  String get neditPickerError =>
      'No se pudo cargar la lista. Inténtalo de nuevo en un momento.';

  @override
  String neditCardNote(String title) {
    return 'Nota: $title';
  }

  @override
  String neditCardTask(String title) {
    return 'Tarea: $title';
  }

  @override
  String get neditCardMissingNote => 'Una nota que ya no existe';

  @override
  String get neditCardMissingTask => 'Una tarea que ya no existe';

  @override
  String get neditAddTag => 'Agregar etiqueta';

  @override
  String neditRemoveTag(String name) {
    return 'Quitar etiqueta $name';
  }

  @override
  String get neditMenu => 'Acciones de la nota';

  @override
  String get neditSaveVersion => 'Guardar una versión ahora';

  @override
  String get neditVersionSaved => 'Versión guardada.';

  @override
  String get neditHistory => 'Historial de versiones';

  @override
  String get neditRelatedTitle => 'Relacionado';

  @override
  String get neditRelatedResize => 'Cambiar tamaño del panel de relacionados';

  @override
  String get neditRelatedErrorTitle =>
      'No se pudieron cargar los elementos relacionados';

  @override
  String get neditRelatedError =>
      'No se cargó lo que está vinculado a esta nota.';

  @override
  String get neditRelatedEmpty =>
      'Aún no hay nada vinculado a esta nota. Vincula una nota o una tarea desde la barra de herramientas.';

  @override
  String get neditBacklinks => 'Mencionada en';

  @override
  String get neditOutgoing => 'Enlaza a';

  @override
  String get neditLinkedTasks => 'Tareas vinculadas';

  @override
  String get neditBack => 'Volver a las notas';

  @override
  String get nverTitle => 'Historial de versiones';

  @override
  String get nverResize =>
      'Cambiar tamaño del panel del historial de versiones';

  @override
  String get nverErrorTitle => 'No se pudieron cargar las versiones';

  @override
  String get nverError =>
      'Las versiones guardadas no se cargaron. No se cambió nada.';

  @override
  String get nverEmptyTitle => 'Aún no hay versiones guardadas';

  @override
  String get nverEmptyBody =>
      'Se guarda una versión mientras escribes, cuando la pides y antes de una restauración.';

  @override
  String nverWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString, $timeString';
  }

  @override
  String get nverReasonAutosave => 'Guardada mientras escribías';

  @override
  String get nverReasonManual => 'Guardada por ti';

  @override
  String get nverReasonPreRestore => 'Conservada antes de una restauración';

  @override
  String get nverReasonConflict => 'De otro dispositivo';

  @override
  String get nverReasonPending => 'De otro dispositivo, aún no conservada';

  @override
  String get nverRestoreTitle => '¿Restaurar esta versión?';

  @override
  String get nverRestoreBody =>
      'La nota vuelve a este texto. Lo que dice ahora se guarda antes como una versión, para que puedas volver a ello.';

  @override
  String get nverRestoreConfirm => 'Restaurar versión';

  @override
  String get nverRestoreKeep => 'Cancelar';

  @override
  String get nverRestoredToast =>
      'Versión restaurada. El texto anterior está en el historial.';

  @override
  String get nverKeepAsVersion => 'Conservar como versión';

  @override
  String get nverRestore => 'Restaurar';

  @override
  String get nverDelete => 'Eliminar versión';

  @override
  String get nverDeletedToast => 'Versión eliminada.';

  @override
  String get nverBack => 'Volver a la lista';

  @override
  String get nverCompareWith => 'Comparar con';

  @override
  String get nverVsCurrent => 'La nota actual';

  @override
  String get nverChanges => 'Cambios';

  @override
  String get nverNoBase => 'No hay nada con qué comparar.';

  @override
  String get nverSame => 'Sin diferencias.';

  @override
  String get nverText => 'Texto de esta versión';

  @override
  String get nverAdded => 'Agregado';

  @override
  String get nverRemoved => 'Eliminado';

  @override
  String get readingTitle => 'Lista de lectura';

  @override
  String get readingNew => 'Agregar un elemento';

  @override
  String get readingQueueUnavailable => 'No se pudieron leer los totales.';

  @override
  String readingQueueOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos por leer',
      one: '1 elemento por leer',
      zero: 'No queda nada por leer',
    );
    return '$_temp0';
  }

  @override
  String readingQueueTime(String time) {
    return 'unos $time';
  }

  @override
  String readingQueueUnestimated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no tienen estimación',
      one: '1 no tiene estimación',
    );
    return '$_temp0';
  }

  @override
  String readingMinutes(int count) {
    return '$count min';
  }

  @override
  String readingHours(int count) {
    return '$count h';
  }

  @override
  String readingHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get readingStatusToRead => 'Por leer';

  @override
  String get readingStatusReading => 'Leyendo';

  @override
  String get readingStatusRead => 'Leído';

  @override
  String get readingStatusAbandoned => 'Descartado';

  @override
  String get readingFilterAll => 'Todos los elementos';

  @override
  String readingFilterStatus(String status, int count) {
    return '$status $count';
  }

  @override
  String get readingFilterPriority => 'Filtrar por prioridad';

  @override
  String get readingPriorityAny => 'Cualquier prioridad';

  @override
  String get readingFilterTag => 'Filtrar por etiqueta';

  @override
  String get readingSortLabel => 'Ordenar elementos';

  @override
  String get readingSortAdded => 'Fecha de adición';

  @override
  String get readingSortTitle => 'Título';

  @override
  String get readingSortPriority => 'Prioridad';

  @override
  String get readingSortEstimate => 'Tiempo de lectura';

  @override
  String readingRated(int stars) {
    return 'Calificado con $stars de 5';
  }

  @override
  String readingOpenLink(String title) {
    return 'Abrir el enlace de $title';
  }

  @override
  String readingMenuLabel(String title) {
    return 'Acciones de $title';
  }

  @override
  String get readingSwipeRead => 'Marcar como leído';

  @override
  String get readingSwipeDrop => 'Descartar';

  @override
  String get readingActionEdit => 'Editar';

  @override
  String get readingActionRead => 'Marcar como leído';

  @override
  String readingActionMoveTo(String status) {
    return 'Mover a $status';
  }

  @override
  String get readingActionConvert => 'Convertir en tarea';

  @override
  String get readingActionOpenTask => 'Abrir la tarea';

  @override
  String get readingActionDelete => 'Eliminar';

  @override
  String readingMovedToast(String status) {
    return 'Movido a $status.';
  }

  @override
  String readingConvertedToast(String title) {
    return 'Tarea creada a partir de $title.';
  }

  @override
  String get readingConvertedAlready => 'Este elemento ya tiene una tarea.';

  @override
  String get readingOpenTask => 'Abrir tarea';

  @override
  String get readingDeletedToast => 'Elemento eliminado.';

  @override
  String get readingLinkFailed => 'No se pudo abrir el enlace.';

  @override
  String readingRateTitle(String title) {
    return 'Terminaste $title';
  }

  @override
  String get readingRateBody =>
      'Agrega una calificación si quieres. Puedes omitirla.';

  @override
  String get readingRateLabel => 'Calificación';

  @override
  String get readingRateNone => 'Sin calificación';

  @override
  String readingRateStars(int stars) {
    return '$stars';
  }

  @override
  String get readingRateSave => 'Marcar como leído';

  @override
  String get readingFormTitleNew => 'Agregar un elemento';

  @override
  String get readingFormTitleEdit => 'Editar elemento';

  @override
  String get readingFormTitle => 'Título';

  @override
  String get readingFormTitleRequired => 'Ponle un título al elemento.';

  @override
  String readingFormTitleTooLong(int max) {
    return 'Usa un título de $max caracteres o menos.';
  }

  @override
  String get readingFormUrl => 'Enlace';

  @override
  String get readingFormOptional => 'Opcional';

  @override
  String get readingFormEstimate => 'Minutos de lectura';

  @override
  String get readingFormEstimateInvalid =>
      'Escribe un número entero de minutos, o déjalo vacío.';

  @override
  String get readingFormPriority => 'Prioridad';

  @override
  String get readingFormPriorityNone => 'Sin prioridad';

  @override
  String get readingFormNotes => 'Notas';

  @override
  String get readingFormAdd => 'Agregar elemento';

  @override
  String get readingUrlMissingScheme =>
      'Este enlace no tiene https:// al principio. Se guarda tal como lo escribiste.';

  @override
  String get readingUrlUnsupported =>
      'Este tipo de enlace no se puede abrir desde aquí. Se guarda tal como lo escribiste.';

  @override
  String get readingUrlInvalid =>
      'Esto no parece una dirección web. Se guarda tal como lo escribiste.';

  @override
  String get readingUrlFix => 'Agregar https://';

  @override
  String get readingEmptyTitle => 'Aún no hay nada por leer';

  @override
  String get readingEmptyBody =>
      'Guarda aquí artículos, enlaces y libros, y luego elige qué leer después.';

  @override
  String get readingEmptyAction => 'Agrega tu primer elemento';

  @override
  String get readingNoResultsTitle => 'Ningún elemento coincide';

  @override
  String get readingNoResultsBody =>
      'Ningún elemento cumple los filtros que elegiste.';

  @override
  String readingNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los filtros ocultan $count elementos',
      one: 'Los filtros ocultan 1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get readingClearFilters => 'Borrar filtros';

  @override
  String get readingLoadErrorTitle => 'No se pudo cargar la lista de lectura';

  @override
  String get readingLoadError =>
      'Tu lista de lectura no se cargó. No se perdió nada.';

  @override
  String get templatesTitle => 'Plantillas';

  @override
  String get templatesNewTask => 'Nueva plantilla de tarea';

  @override
  String get templatesNewProject => 'Nueva plantilla de proyecto';

  @override
  String get templatesKindLabel => 'Tipo de plantilla';

  @override
  String get templatesKindTask => 'Plantillas de tareas';

  @override
  String get templatesKindProject => 'Plantillas de proyectos';

  @override
  String get templatesBuiltIn => 'Integradas';

  @override
  String get templatesCustom => 'Tus plantillas';

  @override
  String get templatesBuiltInErrorTitle =>
      'No se pudieron preparar las plantillas integradas';

  @override
  String get templatesBuiltInError =>
      'Tus propias plantillas no se ven afectadas.';

  @override
  String get templatesLoadErrorTitle => 'No se pudieron cargar las plantillas';

  @override
  String get templatesLoadError =>
      'Tus plantillas no se cargaron. No se perdió nada.';

  @override
  String get templatesCustomEmptyTask =>
      'Aún no has creado una plantilla de tarea. Copia una integrada o empieza una nueva.';

  @override
  String get templatesCustomEmptyProject =>
      'Aún no has creado una plantilla de proyecto. Copia una integrada o empieza una nueva.';

  @override
  String templatesCountTask(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    return '$_temp0';
  }

  @override
  String templatesCountProject(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hitos y tareas',
      one: '1 hito o tarea',
    );
    return '$_temp0';
  }

  @override
  String templatesMenuLabel(String name) {
    return 'Acciones de $name';
  }

  @override
  String get templatesUse => 'Usar plantilla';

  @override
  String get templatesDuplicate => 'Hacer una copia';

  @override
  String get templatesEdit => 'Editar';

  @override
  String get templatesDelete => 'Eliminar';

  @override
  String get templatesShowItems => 'Mostrar lo que crea';

  @override
  String get templatesHideItems => 'Ocultar la lista';

  @override
  String get templatesItemsError => 'No se pudieron leer los elementos.';

  @override
  String get templatesMilestoneMark => 'Hito';

  @override
  String templatesDayOffset(int day) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: '$day días después',
      one: '1 día después',
      zero: 'En la fecha de inicio',
    );
    return '$_temp0';
  }

  @override
  String get templatesOptional => 'Opcional';

  @override
  String templatesCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String templatesDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get templatesDeleteBody =>
      'Se elimina la plantilla. Las tareas y los proyectos ya creados con ella se quedan como están. Puedes deshacerlo justo después.';

  @override
  String get templatesDeleteConfirm => 'Eliminar plantilla';

  @override
  String get templatesDeleteKeep => 'Conservar plantilla';

  @override
  String get templatesDeletedToast => 'Plantilla eliminada.';

  @override
  String templatesAppliedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas creadas.',
      one: '1 tarea creada.',
    );
    return '$_temp0';
  }

  @override
  String templatesAppliedProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones hitos',
      one: '1 hito',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tareas',
      one: '1 tarea',
    );
    return 'Proyecto creado con $_temp0 y $_temp1.';
  }

  @override
  String get templatesOpenProject => 'Abrir proyecto';

  @override
  String templatesApplyTitle(String name) {
    return 'Usar $name';
  }

  @override
  String get templatesApplyBusy => 'Creando';

  @override
  String get templatesApplyFailed =>
      'La plantilla no se aplicó, así que no se agregó nada. Inténtalo de nuevo.';

  @override
  String get templatesApplyProjectName => 'Nombre del proyecto';

  @override
  String get templatesApplyNameRequired => 'Ponle un nombre al proyecto.';

  @override
  String get templatesApplyStart => 'Fecha de inicio';

  @override
  String get templatesApplyProject => 'Agregar las tareas a un proyecto';

  @override
  String get templatesApplyNoProject => 'Sin proyecto';

  @override
  String get templatesApplyArea => 'Área';

  @override
  String get templatesApplyNoArea => 'Sin área';

  @override
  String templatesApplyPreviewTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se crearán $count tareas.',
      one: 'Se creará 1 tarea.',
    );
    return '$_temp0';
  }

  @override
  String templatesApplyPreviewProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones hitos',
      one: '1 hito',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tareas',
      one: '1 tarea',
    );
    return 'Se creará un proyecto con $_temp0 y $_temp1.';
  }

  @override
  String templatesApplyRange(String from, String to) {
    return 'Las fechas van del $from al $to.';
  }

  @override
  String get templatesApplyConfirm => 'Crear';

  @override
  String get templatesEditorTitleNewTask => 'Nueva plantilla de tarea';

  @override
  String get templatesEditorTitleNewProject => 'Nueva plantilla de proyecto';

  @override
  String get templatesEditorTitleEdit => 'Editar plantilla';

  @override
  String get templatesEditorName => 'Nombre';

  @override
  String get templatesEditorNameRequired => 'Ponle un nombre a la plantilla.';

  @override
  String templatesEditorNameTooLong(int max) {
    return 'Usa un nombre de $max caracteres o menos.';
  }

  @override
  String get templatesEditorEmoji => 'Emoji';

  @override
  String get templatesEditorDescription => 'Descripción';

  @override
  String get templatesEditorItems => 'Lo que crea';

  @override
  String get templatesEditorNeedItem => 'Agrega al menos una tarea.';

  @override
  String get templatesEditorItemTitleRequired =>
      'Ponle un título a este elemento.';

  @override
  String get templatesEditorDayInvalid =>
      'El día debe ser un número entero, 0 o más.';

  @override
  String get templatesEditorEstimateInvalid =>
      'La estimación debe ser un número entero de minutos.';

  @override
  String templatesEditorItemTitle(int n) {
    return 'Título de la tarea $n';
  }

  @override
  String templatesEditorMilestoneTitle(int n) {
    return 'Nombre del hito $n';
  }

  @override
  String get templatesEditorItemHint => 'Título de la tarea';

  @override
  String get templatesEditorMilestoneHint => 'Nombre del hito';

  @override
  String templatesEditorDay(int n) {
    return 'Días después de la fecha de inicio, elemento $n';
  }

  @override
  String get templatesEditorDayHint => 'Día';

  @override
  String templatesEditorPriority(int n) {
    return 'Prioridad de la tarea $n';
  }

  @override
  String get templatesEditorPriorityNone => 'Sin prioridad';

  @override
  String templatesEditorEstimate(int n) {
    return 'Minutos de la tarea $n';
  }

  @override
  String get templatesEditorEstimateHint => 'Minutos';

  @override
  String templatesEditorMoveUp(int n) {
    return 'Subir elemento $n';
  }

  @override
  String templatesEditorMoveDown(int n) {
    return 'Bajar elemento $n';
  }

  @override
  String templatesEditorRemove(int n) {
    return 'Quitar elemento $n';
  }

  @override
  String get templatesEditorAddTask => 'Agregar una tarea';

  @override
  String get templatesEditorAddMilestone => 'Agregar un hito';

  @override
  String get finSectionOverview => 'Finanzas';

  @override
  String get finSectionTransactions => 'Transacciones';

  @override
  String get finSectionAccounts => 'Cuentas';

  @override
  String get finSectionTransfers => 'Transferencias';

  @override
  String get finSectionsLabel => 'Secciones de finanzas';

  @override
  String get finBackToOverview => 'Volver a Finanzas';

  @override
  String get finLoadErrorTitle => 'No se pudieron cargar tus cuentas';

  @override
  String get finLoadError => 'No se cambió nada. Inténtalo de nuevo.';

  @override
  String get finRetry => 'Intentar de nuevo';

  @override
  String get finBalanceUnavailable => 'Saldo no disponible';

  @override
  String get finOverviewEmptyTitle => 'Agrega tu primera cuenta';

  @override
  String get finOverviewEmptyBody =>
      'Cada transacción pertenece a una cuenta, como efectivo o una cuenta bancaria. Agrega una para empezar a registrar dinero.';

  @override
  String get finOverviewEmptyAction => 'Agregar una cuenta';

  @override
  String get finNetWorthTitle => 'Patrimonio neto';

  @override
  String finNetWorthIn(String currency) {
    return 'En $currency';
  }

  @override
  String get finAmountEmpty => 'Escribe un monto.';

  @override
  String get finAmountNotANumber =>
      'Usa números y, como máximo, un punto decimal.';

  @override
  String finAmountTooManyDecimals(String currency, int places) {
    String _temp0 = intl.Intl.pluralLogic(
      places,
      locale: localeName,
      other: '$places decimales',
      one: '1 decimal',
      zero: 'ningún decimal',
    );
    return '$currency tiene como máximo $_temp0.';
  }

  @override
  String get finAmountBadGrouping =>
      'Las comas de ese monto están en lugares incorrectos.';

  @override
  String get finAmountTooLarge => 'Ese monto es demasiado grande.';

  @override
  String get finAmountWrongCurrency => 'Ese monto está escrito en otra moneda.';

  @override
  String get finAmountZero => 'El monto debe ser mayor que cero.';

  @override
  String get finAmountNegative => 'El monto no puede ser negativo.';

  @override
  String get finRuleNotFound =>
      'Ese registro ya no existe. Se actualizó la lista.';

  @override
  String get finRuleVoided =>
      'Ese registro fue anulado. Restáuralo primero si quieres cambiarlo.';

  @override
  String get finRuleSuperseded =>
      'Ese registro se corrigió después. Abre su versión actual.';

  @override
  String get finRuleReversalOfReversal =>
      'Un reembolso no se puede reembolsar. Registra una transacción nueva.';

  @override
  String get finRuleAlreadyReversed =>
      'Ese registro ya tiene un reembolso. Solo se puede reembolsar una vez.';

  @override
  String get finRuleHasLiveReversal =>
      'Ese registro tiene un reembolso. Anula primero el reembolso.';

  @override
  String get finRuleReversalOrphan =>
      'Ese reembolso no se puede restaurar mientras el registro que reembolsa esté anulado o corregido.';

  @override
  String get finRuleUnknownAccount => 'Esa cuenta ya no existe.';

  @override
  String get finRuleUnknownGoal => 'Esa meta de ahorro ya no existe.';

  @override
  String get finRuleUnknownDebt => 'Esa deuda ya no existe.';

  @override
  String get finRuleUnknownCategory => 'Esa categoría ya no existe.';

  @override
  String get finRuleInvalid =>
      'Ese registro no es válido. Revisa el monto, la fecha y las cuentas.';

  @override
  String get finRuleCurrencyMismatch =>
      'El monto y la cuenta usan monedas distintas.';

  @override
  String get finRuleNoChange =>
      'No cambió nada que afecte al dinero, así que no se hizo ninguna corrección.';

  @override
  String get finRuleOverpayment =>
      'Ese pago es mayor que lo que queda por pagar.';

  @override
  String get finRuleAccountInUse =>
      'Esta cuenta tiene registros, así que su saldo inicial y su moneda no se pueden cambiar. Concíliala para registrar un ajuste.';

  @override
  String get finRuleNotCurrent =>
      'Ese registro se corrigió o anuló. Edita su versión actual.';

  @override
  String get finRuleDeleteRestricted =>
      'Hay registros que lo usan, así que no se puede eliminar. Archívalo en su lugar.';

  @override
  String get facctAdd => 'Agregar cuenta';

  @override
  String get facctFormTitleNew => 'Nueva cuenta';

  @override
  String get facctFormTitleEdit => 'Editar cuenta';

  @override
  String get facctFormResize => 'Cambiar tamaño del formulario de la cuenta';

  @override
  String get facctFormSave => 'Guardar';

  @override
  String get facctFormCreate => 'Agregar cuenta';

  @override
  String get facctCancel => 'Cancelar';

  @override
  String get facctFieldName => 'Nombre';

  @override
  String get facctFieldKind => 'Tipo';

  @override
  String get facctFieldCurrency => 'Moneda';

  @override
  String get facctFieldOpening => 'Saldo inicial';

  @override
  String get facctFieldColour => 'Color';

  @override
  String get facctFieldOptional => 'Opcional';

  @override
  String get facctNameRequired => 'Ponle un nombre a la cuenta.';

  @override
  String get facctOpeningHelp =>
      'Lo que tiene la cuenta antes de tu primer registro. No se puede cambiar cuando la cuenta ya tiene registros.';

  @override
  String get facctOpeningLocked =>
      'Bloqueado: esta cuenta tiene registros. Para cambiar lo que contiene, concíliala.';

  @override
  String get facctCurrencyLocked =>
      'La moneda no se puede cambiar cuando la cuenta ya tiene registros.';

  @override
  String get facctKindCash => 'Efectivo';

  @override
  String get facctKindBank => 'Cuenta bancaria';

  @override
  String get facctKindCard => 'Tarjeta';

  @override
  String get facctKindWallet => 'Billetera digital';

  @override
  String get facctLoadErrorTitle => 'No se pudieron cargar las cuentas';

  @override
  String get facctLoadError => 'No se cambió nada. Inténtalo de nuevo.';

  @override
  String get facctRetry => 'Intentar de nuevo';

  @override
  String get facctEmptyTitle => 'Aún no hay cuentas';

  @override
  String get facctEmptyBody =>
      'Todo lo que registras pertenece a una cuenta, como efectivo o una cuenta bancaria. Agrega una para empezar.';

  @override
  String get facctEmptyAction => 'Agregar una cuenta';

  @override
  String facctTotalIn(String currency) {
    return 'Total en $currency';
  }

  @override
  String facctActions(String name) {
    return 'Acciones de $name';
  }

  @override
  String facctKindAndCurrency(String kind, String currency) {
    return '$kind · $currency';
  }

  @override
  String facctOpeningLine(String amount) {
    return 'Inicial $amount';
  }

  @override
  String get facctNoRecords => 'Aún no hay registros';

  @override
  String facctActivityLine(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros',
      one: '$count registro',
    );
    return '$_temp0, el último el $dateString';
  }

  @override
  String get facctViewTransactions => 'Ver transacciones';

  @override
  String get facctArchivedTitle => 'Archivadas';

  @override
  String get facctMenuEdit => 'Editar';

  @override
  String get facctMenuReconcile => 'Conciliar';

  @override
  String get facctMenuMoveUp => 'Subir';

  @override
  String get facctMenuMoveDown => 'Bajar';

  @override
  String get facctMenuArchive => 'Archivar';

  @override
  String get facctMenuUnarchive => 'Desarchivar';

  @override
  String get facctMenuDelete => 'Eliminar';

  @override
  String facctToastArchived(String name) {
    return '$name archivada.';
  }

  @override
  String facctToastDeleted(String name) {
    return '$name eliminada.';
  }

  @override
  String facctToastAdjusted(String amount) {
    return 'Ajuste de $amount registrado.';
  }

  @override
  String facctDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get facctDeleteBody =>
      'No tiene registros, así que no se pierde nada. Puedes deshacerlo justo después.';

  @override
  String get facctDeleteConfirm => 'Eliminar cuenta';

  @override
  String facctBlockedTitle(String name) {
    return '$name tiene registros';
  }

  @override
  String facctBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros usan esta cuenta',
      one: '1 registro usa esta cuenta',
    );
    return '$_temp0. Una cuenta con registros no se puede eliminar, porque su historial debe seguir siendo legible. Archívala en su lugar: sale de las listas de selección y conserva su historial.';
  }

  @override
  String get facctBlockedArchive => 'Archivar en su lugar';

  @override
  String facctReconcileTitle(String name) {
    return 'Conciliar $name';
  }

  @override
  String get facctReconcileIntro =>
      'Escribe el saldo que muestra tu banco o billetera. TaskFlow lo compara con lo que suman tus registros.';

  @override
  String get facctReconcileComputed => 'Calculado a partir de los registros';

  @override
  String get facctReconcileField => 'Saldo que muestra el banco o la billetera';

  @override
  String get facctReconcileMatches => 'Coincide. No hay nada que registrar.';

  @override
  String facctReconcileLower(String amount) {
    return 'Tus registros están $amount por debajo de lo que indicaste.';
  }

  @override
  String facctReconcileHigher(String amount) {
    return 'Tus registros están $amount por encima de lo que indicaste.';
  }

  @override
  String get facctReconcileUnavailable =>
      'El saldo calculado no está disponible, así que no hay con qué comparar.';

  @override
  String get facctReconcileReason => 'Motivo del ajuste';

  @override
  String get facctReconcileReasonDefault => 'Conciliado con el saldo indicado';

  @override
  String get facctReconcileReasonRequired => 'Indica un motivo para el ajuste.';

  @override
  String get facctReconcileRecord => 'Registrar ajuste';

  @override
  String get facctReconcileClose => 'Cerrar';

  @override
  String get fformTitleNew => 'Nueva transacción';

  @override
  String get fformTitleEdit => 'Editar transacción';

  @override
  String get fformResize => 'Cambiar tamaño del formulario de transacción';

  @override
  String get fformKindLabel => 'Tipo';

  @override
  String get fformKindExpense => 'Gasto';

  @override
  String get fformKindIncome => 'Ingreso';

  @override
  String get fformKindTransfer => 'Transferencia';

  @override
  String get fformTransferInEdit =>
      'Una transacción no se puede convertir en transferencia. Registra una transferencia.';

  @override
  String fformFieldAmount(String currency) {
    return 'Monto ($currency)';
  }

  @override
  String get fformClearAmount => 'Borrar el monto';

  @override
  String get fformFieldAccount => 'Cuenta';

  @override
  String get fformAccountHint => 'Elige una cuenta';

  @override
  String get fformAccountEmpty => 'Aún no hay cuentas. Agrega una en Cuentas.';

  @override
  String get fformAccountNeeded => 'Elige una cuenta.';

  @override
  String fformAccountOption(String name, String balance) {
    return '$name, $balance';
  }

  @override
  String fformAccountOptionUnavailable(String name) {
    return '$name, saldo no disponible';
  }

  @override
  String get fformFieldCategory => 'Categoría';

  @override
  String get fformCategoryHint => 'Elige una categoría';

  @override
  String get fformCategoryEmpty => 'Aún no hay categorías para este tipo.';

  @override
  String get fformCategoryNeeded => 'Elige una categoría.';

  @override
  String get fformFrequent => 'De uso frecuente';

  @override
  String get fformFieldDate => 'Fecha';

  @override
  String get fformFieldDescription => 'Descripción';

  @override
  String get fformFieldOptional => 'Opcional';

  @override
  String get fformReceipts => 'Comprobantes';

  @override
  String get fformReceiptAttach => 'Adjuntar un comprobante';

  @override
  String fformReceiptStaged(String name) {
    return '$name se adjuntará al guardar.';
  }

  @override
  String fformReceiptRemove(String name) {
    return 'Quitar $name';
  }

  @override
  String fformReceiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comprobantes adjuntos',
      one: '1 comprobante adjunto',
    );
    return '$_temp0';
  }

  @override
  String get fformReceiptTooLarge => 'Ese archivo pesa más de 10 MB.';

  @override
  String get fformReceiptWrongType =>
      'Adjunta una foto (JPG, PNG, WebP o HEIC) o un PDF.';

  @override
  String get fformReceiptFailed =>
      'La transacción se guardó, pero no se pudo adjuntar el comprobante.';

  @override
  String get fformRecent => 'Usar una reciente';

  @override
  String fformRecentItem(String label, String amount) {
    return '$label, $amount';
  }

  @override
  String get fformRecentNoDescription => 'Sin descripción';

  @override
  String get fformSave => 'Guardar';

  @override
  String get fformSaveAnother => 'Guardar y agregar otra';

  @override
  String get fformCancel => 'Cancelar';

  @override
  String get fformSavedAnother => 'Guardado. Listo para la siguiente.';

  @override
  String get fformCorrectionBanner =>
      'Al guardar se crea una corrección. El original se conserva en el historial.';

  @override
  String get fformPreviewNow => 'Saldo actual';

  @override
  String get fformPreviewAfter => 'Saldo al guardar';

  @override
  String get fformPreviewBelowZero =>
      'Esto deja la cuenta por debajo de cero. Aún puedes guardar.';

  @override
  String get fformKeypadLabel => 'Teclado de montos';

  @override
  String get fformKeypadDecimal => 'Punto decimal';

  @override
  String get fformKeypadDecimalOff => 'Punto decimal, no se usa en esta moneda';

  @override
  String get fformKeypadBackspace =>
      'Retroceso, mantén pulsado para borrar todo';

  @override
  String get ftxAdd => 'Agregar transacción';

  @override
  String get ftxAudit => 'Vista de auditoría';

  @override
  String get ftxAuditEmptyBody =>
      'Las transacciones corregidas y eliminadas aparecen aquí, con el motivo y la hora.';

  @override
  String get ftxAuditEmptyTitle => 'No se ha corregido ni eliminado nada';

  @override
  String get ftxAuditErrorTitle => 'No se pudo cargar la vista de auditoría';

  @override
  String get ftxAuditHistory => 'Mostrar historial';

  @override
  String get ftxAuditIntro =>
      'Estas transacciones no cuentan en tus saldos. Se conservan para que veas qué cambió y cuándo.';

  @override
  String get ftxAuditResize => 'Cambiar tamaño de la vista de auditoría';

  @override
  String get ftxAuditRestore => 'Restaurar';

  @override
  String get ftxAuditTitle => 'Vista de auditoría';

  @override
  String get ftxBulkClear => 'Borrar selección';

  @override
  String get ftxBulkDelete => 'Eliminar';

  @override
  String get ftxBulkMixedTypes =>
      'Selecciona solo ingresos o solo gastos para cambiar la categoría.';

  @override
  String get ftxBulkRecategorise => 'Cambiar categoría';

  @override
  String ftxBulkStopped(int done, int total, String reason) {
    return 'Se eliminaron $done de $total. Se detuvo: $reason';
  }

  @override
  String get ftxCancel => 'Cancelar';

  @override
  String get ftxColAccount => 'Cuenta';

  @override
  String get ftxColActions => 'Acciones';

  @override
  String get ftxColAmount => 'Monto';

  @override
  String get ftxColCategory => 'Categoría';

  @override
  String get ftxColDate => 'Fecha';

  @override
  String get ftxColDescription => 'Descripción';

  @override
  String get ftxColRunning => 'Neto acumulado';

  @override
  String ftxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transacciones',
      one: '1 transacción',
    );
    return '$_temp0';
  }

  @override
  String get ftxDeleteHasRefund =>
      'Esta transacción tiene un reembolso. Elimina primero el reembolso.';

  @override
  String get ftxEmptyBody =>
      'Registra el dinero que gastas o recibes. Cada registro se conserva en el historial, así que un error siempre se puede corregir.';

  @override
  String get ftxEmptyNoAccountAction => 'Agregar una cuenta';

  @override
  String get ftxEmptyNoAccountBody =>
      'Cada transacción pertenece a una cuenta. Agrega una primero.';

  @override
  String get ftxEmptyNoAccountTitle => 'Primero agrega una cuenta';

  @override
  String get ftxEmptyTitle => 'Aún no hay transacciones';

  @override
  String get ftxFieldAccount => 'Cuenta';

  @override
  String get ftxFieldAmount => 'Monto';

  @override
  String get ftxFieldCategory => 'Categoría';

  @override
  String get ftxFieldDate => 'Fecha';

  @override
  String get ftxFieldDescription => 'Descripción';

  @override
  String get ftxFieldType => 'Tipo';

  @override
  String get ftxFilterAccount => 'Cuenta';

  @override
  String get ftxFilterAllAccounts => 'Todas las cuentas';

  @override
  String get ftxFilterAllCategories => 'Todas las categorías';

  @override
  String get ftxFilterAnyDate => 'Cualquier fecha';

  @override
  String get ftxFilterCategory => 'Categoría';

  @override
  String get ftxFilterClear => 'Borrar filtros';

  @override
  String get ftxFilterCurrency => 'Moneda';

  @override
  String get ftxFilterFrom => 'Desde';

  @override
  String get ftxFilterTo => 'Hasta';

  @override
  String get ftxFilterType => 'Tipo';

  @override
  String get ftxFilterTypeAll => 'Todos';

  @override
  String get ftxFilters => 'Filtros';

  @override
  String get ftxFiltersOn => 'Filtros (activos)';

  @override
  String get ftxGroupBy => 'Agrupar por';

  @override
  String get ftxGroupCategory => 'Categoría';

  @override
  String get ftxGroupDay => 'Día';

  @override
  String get ftxGroupMonth => 'Mes';

  @override
  String get ftxGroupNone => 'Sin agrupar';

  @override
  String get ftxGroupWeek => 'Semana';

  @override
  String ftxHeaderAsc(String column) {
    return '$column, orden ascendente';
  }

  @override
  String ftxHeaderDesc(String column) {
    return '$column, orden descendente';
  }

  @override
  String ftxHeadingDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String ftxHeadingMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String ftxHeadingNet(String net) {
    return 'Neto $net';
  }

  @override
  String get ftxHeadingUncategorised => 'Sin categoría';

  @override
  String ftxHeadingWeek(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Semana del $dateString';
  }

  @override
  String ftxHistoryChange(String field, String before, String after) {
    return '$field: $before a $after';
  }

  @override
  String get ftxHistoryChanged => 'Qué cambió';

  @override
  String ftxHistoryCorrection(int n) {
    return 'Corrección $n';
  }

  @override
  String get ftxHistoryCurrent => 'Versión actual';

  @override
  String get ftxHistoryErrorTitle => 'No se pudo cargar el historial';

  @override
  String get ftxHistoryGone => 'Esta transacción ya no existe.';

  @override
  String ftxHistoryLine(String type, String account, String date) {
    return '$type en $account, $date';
  }

  @override
  String get ftxHistoryNotCounted => 'No cuenta: perdió una edición simultánea';

  @override
  String get ftxHistoryOriginal => 'Original';

  @override
  String ftxHistoryRefundOf(String summary) {
    return 'Reembolso de $summary';
  }

  @override
  String ftxHistoryRefundedBy(String summary) {
    return 'Reembolsada por $summary';
  }

  @override
  String get ftxHistoryReplaced => 'Reemplazada por una corrección';

  @override
  String get ftxHistoryResize => 'Cambiar tamaño del historial';

  @override
  String get ftxHistoryTitle => 'Historial';

  @override
  String get ftxHistoryVoided => 'Eliminada (anulada)';

  @override
  String get ftxLoadError => 'No se cambió nada. Inténtalo de nuevo.';

  @override
  String get ftxLoadErrorTitle => 'No se pudieron cargar las transacciones';

  @override
  String get ftxMenuDelete => 'Eliminar';

  @override
  String get ftxMenuDuplicate => 'Duplicar';

  @override
  String get ftxMenuEdit => 'Editar';

  @override
  String get ftxMenuHistory => 'Historial';

  @override
  String get ftxMenuReverse => 'Revertir (reembolso)';

  @override
  String get ftxNarrow => 'Estrechar columna';

  @override
  String get ftxNoCategory => 'Sin categoría';

  @override
  String get ftxNoDescription => 'Sin descripción';

  @override
  String get ftxNoMatchBody => 'Ninguna transacción coincide con los filtros.';

  @override
  String get ftxNoMatchTitle => 'Nada coincide';

  @override
  String ftxNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los filtros ocultan $count transacciones',
      one: 'Los filtros ocultan 1 transacción',
    );
    return '$_temp0';
  }

  @override
  String get ftxOptional => 'Opcional';

  @override
  String get ftxRecategoriseBody =>
      'Solo cambia la categoría. No se crea ningún registro en el historial.';

  @override
  String get ftxRecategoriseConfirm => 'Cambiar categoría';

  @override
  String get ftxRecategoriseEmpty => 'No hay categorías';

  @override
  String get ftxRecategoriseHint => 'Elige una categoría';

  @override
  String ftxRecategoriseTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transacciones',
      one: '1 transacción',
    );
    return 'Cambiar la categoría de $_temp0';
  }

  @override
  String get ftxRetry => 'Intentar de nuevo';

  @override
  String get ftxReverseAlready => 'Esta transacción ya fue reembolsada.';

  @override
  String ftxReverseBody(String summary) {
    return '$summary\n\nEsto registra un reembolso: un movimiento opuesto en la fecha de abajo. Ambos se quedan en el historial, vinculados, y se compensan. Úsalo cuando el dinero realmente volvió. Para corregir un error, usa Editar.';
  }

  @override
  String get ftxReverseConfirm => 'Registrar reembolso';

  @override
  String get ftxReverseDate => 'Fecha del reembolso';

  @override
  String get ftxReverseNote => 'Nota';

  @override
  String get ftxReverseOfReversal => 'Un reembolso no se puede reembolsar.';

  @override
  String get ftxReverseTitle => '¿Revertir esta transacción?';

  @override
  String ftxRowActions(String name) {
    return 'Acciones de $name';
  }

  @override
  String ftxRowMeta(String account, String category) {
    return '$account · $category';
  }

  @override
  String ftxRowSummary(String label, String amount) {
    return '$label, $amount';
  }

  @override
  String get ftxSearchClear => 'Borrar búsqueda';

  @override
  String get ftxSearchHint => 'Buscar descripciones';

  @override
  String get ftxSearchLabel => 'Buscar transacciones';

  @override
  String get ftxSelectAll => 'Seleccionar todas las transacciones';

  @override
  String ftxSelectRow(String name) {
    return 'Seleccionar $name';
  }

  @override
  String ftxSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionadas',
      one: '1 seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get ftxTableLabel => 'Transacciones';

  @override
  String get ftxTagEdited => 'Editada';

  @override
  String get ftxTagEditedHint => 'Abre el historial de esta transacción';

  @override
  String get ftxTagReceipt => 'Tiene comprobante';

  @override
  String get ftxTagRefund => 'Reembolso';

  @override
  String get ftxTagRefundHint =>
      'Abre el reembolso y la transacción que reembolsa';

  @override
  String get ftxTagRefunded => 'Reembolsada';

  @override
  String get ftxTagRefundedHint => 'Abre la transacción y su reembolso';

  @override
  String get ftxToastCorrected =>
      'Guardada como corrección. El original se conserva en el historial.';

  @override
  String get ftxToastEdited => 'Cambios guardados.';

  @override
  String ftxToastRecategorised(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transacciones',
      one: '1 transacción',
    );
    return 'Categoría cambiada en $_temp0.';
  }

  @override
  String get ftxToastRestored => 'Transacción restaurada.';

  @override
  String get ftxToastReversed => 'Reembolso registrado.';

  @override
  String get ftxToastSaved => 'Transacción guardada.';

  @override
  String get ftxToastVoided =>
      'Transacción eliminada. Se conserva en el historial.';

  @override
  String ftxToastVoidedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transacciones eliminadas',
      one: '1 transacción eliminada',
    );
    return '$_temp0. Se conservan en el historial.';
  }

  @override
  String get ftxTotalExpense => 'Gastos';

  @override
  String get ftxTotalIncome => 'Ingresos';

  @override
  String get ftxTotalNet => 'Neto';

  @override
  String get ftxTypeExpense => 'Gasto';

  @override
  String get ftxTypeIncome => 'Ingreso';

  @override
  String get ftxUndoVoidReason => 'Deshecho justo después de ingresarlo';

  @override
  String ftxVoidBody(String summary) {
    return '$summary\n\nEliminar la anula: deja de contar en tu saldo y tus totales, y se queda en el historial, donde puedes restaurarla.';
  }

  @override
  String ftxVoidBodyMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transacciones',
      one: '1 transacción',
    );
    return 'Eliminar anula $_temp0: dejan de contar en tu saldo y tus totales, y se quedan en el historial, donde puedes restaurarlas.';
  }

  @override
  String get ftxVoidConfirm => 'Eliminar';

  @override
  String get ftxVoidReason => 'Motivo';

  @override
  String ftxVoidReasonLine(String reason) {
    return 'Motivo: $reason';
  }

  @override
  String get ftxVoidTitle => '¿Eliminar esta transacción?';

  @override
  String ftxVoidTitleMany(int count) {
    return '¿Eliminar $count transacciones?';
  }

  @override
  String ftxVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Anulada el $dateString a las $timeString';
  }

  @override
  String get ftxWiden => 'Ensanchar columna';

  @override
  String get fxferAccountEmpty => 'Aún no hay cuentas. Agrega una en Cuentas.';

  @override
  String get fxferAccountHint => 'Elige una cuenta';

  @override
  String fxferAccountOption(String name, String balance) {
    return '$name, $balance';
  }

  @override
  String fxferAccountOptionUnavailable(String name) {
    return '$name, saldo no disponible';
  }

  @override
  String get fxferAdd => 'Agregar transferencia';

  @override
  String get fxferAudit => 'Vista de auditoría';

  @override
  String get fxferAuditEmptyBody =>
      'Las transferencias corregidas y eliminadas aparecen aquí, con el motivo y la hora.';

  @override
  String get fxferAuditEmptyTitle => 'No se ha corregido ni eliminado nada';

  @override
  String get fxferAuditErrorTitle => 'No se pudo cargar la vista de auditoría';

  @override
  String get fxferAuditIntro =>
      'Estas transferencias no mueven ningún saldo. Se conservan para que veas qué cambió y cuándo.';

  @override
  String fxferAuditLine(String from, String to, String date) {
    return '$from a $to, $date';
  }

  @override
  String get fxferAuditNotCounted => 'No cuenta: perdió una edición simultánea';

  @override
  String get fxferAuditReplaced => 'Reemplazada por una corrección';

  @override
  String get fxferAuditResize => 'Cambiar tamaño de la vista de auditoría';

  @override
  String get fxferAuditRestore => 'Restaurar';

  @override
  String get fxferAuditTitle => 'Vista de auditoría';

  @override
  String get fxferAuditVoided => 'Eliminada (anulada)';

  @override
  String get fxferBelowZero =>
      'Esto deja la cuenta de origen por debajo de cero. Aún puedes guardar.';

  @override
  String get fxferCancel => 'Cancelar';

  @override
  String get fxferColActions => 'Acciones';

  @override
  String get fxferColAmount => 'Monto';

  @override
  String get fxferColDate => 'Fecha';

  @override
  String get fxferColDescription => 'Descripción';

  @override
  String get fxferColFee => 'Comisión';

  @override
  String get fxferColFrom => 'De';

  @override
  String get fxferColTo => 'A';

  @override
  String get fxferDeleteHasReversal =>
      'Esta transferencia tiene una reversión. Elimina primero la reversión.';

  @override
  String get fxferEmptyBody =>
      'Mueve dinero entre tus cuentas, con una comisión opcional. Cada transferencia se conserva en el historial.';

  @override
  String get fxferEmptyNeedAction => 'Agregar una cuenta';

  @override
  String get fxferEmptyNeedBody =>
      'Una transferencia mueve dinero entre dos cuentas.';

  @override
  String get fxferEmptyNeedTitle => 'Primero agrega una segunda cuenta';

  @override
  String get fxferEmptyTitle => 'Aún no hay transferencias';

  @override
  String get fxferFeeAccountHelp =>
      'La comisión se cobra de esta cuenta. No forma parte del monto que llega.';

  @override
  String fxferFeeLine(String fee, String account) {
    return 'Comisión $fee, pagada por $account';
  }

  @override
  String fxferFieldAmount(String currency) {
    return 'Monto ($currency)';
  }

  @override
  String get fxferFieldDate => 'Fecha';

  @override
  String get fxferFieldDescription => 'Descripción';

  @override
  String fxferFieldFee(String currency) {
    return 'Comisión ($currency)';
  }

  @override
  String get fxferFieldFeeAccount => 'Cuenta que paga la comisión';

  @override
  String get fxferFieldFrom => 'Cuenta de origen';

  @override
  String get fxferFieldTo => 'Cuenta de destino';

  @override
  String get fxferFilterAccount => 'Cuenta';

  @override
  String get fxferFilterAll => 'Todas las cuentas';

  @override
  String get fxferFilterAnyDate => 'Cualquier fecha';

  @override
  String get fxferFilterClear => 'Borrar filtros';

  @override
  String get fxferFilterFrom => 'Desde';

  @override
  String get fxferFilterTo => 'Hasta';

  @override
  String get fxferFormResize =>
      'Cambiar tamaño del formulario de transferencia';

  @override
  String get fxferFormTitleEdit => 'Editar transferencia';

  @override
  String get fxferFormTitleNew => 'Nueva transferencia';

  @override
  String get fxferFromNeeded => 'Elige la cuenta de la que sale el dinero.';

  @override
  String get fxferLoadError => 'No se cambió nada. Inténtalo de nuevo.';

  @override
  String get fxferLoadErrorTitle => 'No se pudieron cargar las transferencias';

  @override
  String get fxferMenuDelete => 'Eliminar';

  @override
  String get fxferMenuEdit => 'Editar';

  @override
  String get fxferMenuReverse => 'Revertir (rebotada)';

  @override
  String get fxferNarrow => 'Estrechar columna';

  @override
  String get fxferNeedTwo =>
      'Una transferencia necesita dos cuentas. Primero agrega otra cuenta.';

  @override
  String get fxferNoMatchBody =>
      'Ninguna transferencia coincide con los filtros.';

  @override
  String get fxferNoMatchTitle => 'Nada coincide';

  @override
  String fxferNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los filtros ocultan $count transferencias',
      one: 'Los filtros ocultan 1 transferencia',
    );
    return '$_temp0';
  }

  @override
  String get fxferOptional => 'Opcional';

  @override
  String get fxferRetry => 'Intentar de nuevo';

  @override
  String get fxferReverseAlready => 'Esta transferencia ya fue revertida.';

  @override
  String fxferReverseBody(String summary) {
    return '$summary\n\nEsto registra que la transferencia rebotó: el monto vuelve a la cuenta de origen en la fecha de abajo. Ambos se quedan en el historial, vinculados. Una comisión se queda con el banco. Para corregir un error, usa Editar.';
  }

  @override
  String get fxferReverseConfirm => 'Registrar reversión';

  @override
  String get fxferReverseOfReversal => 'Una reversión no se puede revertir.';

  @override
  String get fxferReverseTitle => '¿Revertir esta transferencia?';

  @override
  String fxferRoute(String from, String to) {
    return '$from a $to';
  }

  @override
  String fxferRowActions(String name) {
    return 'Acciones de $name';
  }

  @override
  String get fxferSameAccount => 'Elige dos cuentas distintas.';

  @override
  String get fxferSave => 'Guardar';

  @override
  String get fxferSelectAll => 'Seleccionar todas las transferencias';

  @override
  String fxferSelectRow(String name) {
    return 'Seleccionar $name';
  }

  @override
  String get fxferSourceAfter => 'Saldo del origen al guardar';

  @override
  String get fxferSourceNow => 'Saldo actual del origen';

  @override
  String fxferSummary(String from, String to, String amount) {
    return '$from a $to, $amount';
  }

  @override
  String get fxferTableLabel => 'Transferencias';

  @override
  String get fxferTagBounced => 'Reversión';

  @override
  String get fxferTagEdited => 'Editada';

  @override
  String get fxferTagEditedHint => 'Abre la vista de auditoría';

  @override
  String get fxferTagReversed => 'Revertida';

  @override
  String get fxferToEmpty => 'Ninguna otra cuenta tiene esta moneda.';

  @override
  String get fxferToNeeded => 'Elige la cuenta a la que va el dinero.';

  @override
  String fxferToastBelowZero(String account, String balance) {
    return '$account ahora está por debajo de cero: $balance.';
  }

  @override
  String get fxferToastCorrected =>
      'Guardada como corrección. El original se conserva en el historial.';

  @override
  String get fxferToastEdited => 'Descripción guardada.';

  @override
  String get fxferToastRestored => 'Transferencia restaurada.';

  @override
  String get fxferToastReversed => 'Reversión registrada.';

  @override
  String get fxferToastSaved => 'Transferencia guardada.';

  @override
  String get fxferToastVoided =>
      'Transferencia eliminada. Se conserva en el historial.';

  @override
  String fxferVoidBody(String summary) {
    return '$summary\n\nEliminar la anula: deja de mover dinero entre las cuentas y se queda en el historial, donde puedes restaurarla.';
  }

  @override
  String fxferVoidReasonLine(String reason) {
    return 'Motivo: $reason';
  }

  @override
  String get fxferVoidTitle => '¿Eliminar esta transferencia?';

  @override
  String fxferVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Anulada el $dateString a las $timeString';
  }

  @override
  String get fxferWiden => 'Ensanchar columna';

  @override
  String fcomMonthName(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$monthString';
  }

  @override
  String get fcomMonthNext => 'Mes siguiente';

  @override
  String get fcomMonthPrevious => 'Mes anterior';

  @override
  String get fbudAdd => 'Definir un límite';

  @override
  String get fbudAddNoCategory =>
      'Todas las categorías de gasto ya tienen un límite este mes.';

  @override
  String fbudBarSpoken(int percent) {
    return '$percent por ciento del límite usado';
  }

  @override
  String get fbudCancel => 'Cancelar';

  @override
  String get fbudCategoryEmpty => 'No hay categorías de gasto para elegir.';

  @override
  String get fbudCategoryHint => 'Elige una categoría';

  @override
  String get fbudCategoryNeeded => 'Elige una categoría.';

  @override
  String get fbudCopy => 'Copiar los límites del mes pasado';

  @override
  String fbudCopyBody(int count, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count límites de $from se escribirán en $to.',
      one: 'Un límite de $from se escribirá en $to.',
    );
    return '$_temp0 Una categoría que ya tiene su propio límite en $to se deja como está.';
  }

  @override
  String get fbudCopyClose => 'Cerrar';

  @override
  String get fbudCopyConfirm => 'Copiar límites';

  @override
  String fbudCopyLine(String name, String limit) {
    return '$name: $limit';
  }

  @override
  String fbudCopyMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count más',
      one: 'y uno más',
    );
    return '$_temp0';
  }

  @override
  String fbudCopyNothing(String from, String to) {
    return '$from no tiene límites propios que copiar, o $to ya tiene el suyo para cada uno. Un límite definido antes sigue aplicándose a $to.';
  }

  @override
  String fbudCopyTitle(String to) {
    return '¿Copiar límites a $to?';
  }

  @override
  String get fbudCurrencyLabel => 'Moneda';

  @override
  String fbudEditorApplies(String month) {
    return 'Este límite se aplica a $month y a todos los meses siguientes hasta que definas otro.';
  }

  @override
  String fbudEditorInheritedNote(DateTime from, String month) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMMM(localeName);
    final String fromString = fromDateFormat.format(from);

    return '$month usa el límite definido para $fromString. Al guardar se escribe un límite solo para $month; $fromString se queda como estaba.';
  }

  @override
  String get fbudEditorResize => 'Ensanchar panel';

  @override
  String get fbudEditorTitleEdit => 'Editar límite';

  @override
  String get fbudEditorTitleNew => 'Definir un límite';

  @override
  String get fbudEmptyBody =>
      'Elige una categoría y lo máximo que quieres gastar en ella cada mes. Abajo hay límites basados en lo que gastaste en los últimos tres meses.';

  @override
  String get fbudEmptyBodyNoHistory =>
      'Elige una categoría y lo máximo que quieres gastar en ella cada mes. Cuando tengas un mes de gastos, aquí se sugerirán límites.';

  @override
  String get fbudEmptyTitle => 'Aún no hay presupuestos';

  @override
  String get fbudFieldCategory => 'Categoría';

  @override
  String fbudFieldLimit(String currency) {
    return 'Límite mensual ($currency)';
  }

  @override
  String get fbudFieldThreshold => 'Avisarme al (porcentaje)';

  @override
  String fbudGoalAmounts(String saved, String target) {
    return '$saved de $target';
  }

  @override
  String fbudGoalBarSpoken(String name, int percent) {
    return '$name: $percent por ciento ahorrado';
  }

  @override
  String fbudGoalLine(String name, int percent) {
    return '$name, $percent por ciento';
  }

  @override
  String get fbudHistoryClose => 'Cerrar';

  @override
  String get fbudHistoryError => 'No se pudo leer el historial.';

  @override
  String fbudHistoryTitle(String name) {
    return '$name: últimos meses';
  }

  @override
  String fbudInheritedFrom(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return 'Límite heredado de $monthString';
  }

  @override
  String get fbudLoadError =>
      'No se pudieron leer los presupuestos. Mejor no mostrar nada que una cifra incorrecta.';

  @override
  String get fbudLoadErrorTitle => 'No se pudieron cargar los presupuestos';

  @override
  String get fbudMenuEdit => 'Editar límite';

  @override
  String fbudMenuGoToOrigin(String origin) {
    return 'Ir a $origin';
  }

  @override
  String get fbudMenuHistory => 'Historial';

  @override
  String get fbudMenuRemove => 'Quitar límite';

  @override
  String fbudNoneThisMonth(String month) {
    return 'Aún no se aplica ningún límite a $month. Define uno o copia los límites del mes pasado.';
  }

  @override
  String fbudOverallLine(String state, int percent) {
    return '$state: $percent por ciento del límite total usado';
  }

  @override
  String fbudPercentAndAlert(int percent, int alert) {
    return '$percent por ciento usado. Avisa al $alert por ciento.';
  }

  @override
  String fbudRemoveInherited(String origin) {
    return 'Este límite viene de $origin. Quítalo allí.';
  }

  @override
  String fbudRowActions(String name) {
    return 'Acciones de $name';
  }

  @override
  String fbudRowSpoken(String name, String state, String amounts) {
    return '$name. $state. $amounts';
  }

  @override
  String get fbudSave => 'Guardar';

  @override
  String get fbudSavingsError => 'No se pudieron leer las metas de ahorro.';

  @override
  String get fbudSavingsNone =>
      'No hay metas de ahorro abiertas en esta moneda.';

  @override
  String get fbudSavingsTitle => 'Metas de ahorro';

  @override
  String fbudSetLimitFor(String name) {
    return 'Definir un límite para $name';
  }

  @override
  String fbudSpentLeft(String spent, String limit, String left) {
    return 'Gastado $spent de $limit. Quedan $left.';
  }

  @override
  String fbudSpentOnly(String spent) {
    return 'Gastado $spent. Sin límite.';
  }

  @override
  String fbudSpentOver(String spent, String limit, String over) {
    return 'Gastado $spent de $limit. Te pasaste por $over.';
  }

  @override
  String get fbudStateAt => 'En el límite';

  @override
  String get fbudStateNear => 'Cerca del límite';

  @override
  String get fbudStateNoLimit => 'Sin límite definido';

  @override
  String get fbudStateNoSpend => 'Aún sin gastos';

  @override
  String get fbudStateOver => 'Presupuesto excedido';

  @override
  String get fbudStateUnder => 'Dentro del plan';

  @override
  String fbudSuggestLine(String name, String limit) {
    return '$name: $limit al mes';
  }

  @override
  String get fbudSuggestTitle => 'Sugeridos según tus últimos tres meses';

  @override
  String fbudSuggestUse(String name) {
    return 'Usar para $name';
  }

  @override
  String fbudSummarySpoken(
      String month, String spent, String budgeted, String state) {
    return '$month: gastado $spent de $budgeted. $state.';
  }

  @override
  String fbudSummaryTitle(String month) {
    return 'Presupuesto de $month';
  }

  @override
  String get fbudThresholdHelp =>
      'El presupuesto muestra una advertencia cuando se gasta esta parte del límite. De 1 a 100.';

  @override
  String get fbudThresholdInvalid => 'Escribe un número entero del 1 al 100.';

  @override
  String get fbudTitle => 'Presupuestos';

  @override
  String fbudToastCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count límites copiados.',
      one: 'Un límite copiado.',
    );
    return '$_temp0';
  }

  @override
  String get fbudToastRemoved => 'Límite quitado.';

  @override
  String get fbudToastSaved => 'Límite guardado.';

  @override
  String get fbudTotalBudgeted => 'Presupuestado';

  @override
  String get fbudTotalOver => 'Excedido en';

  @override
  String get fbudTotalRemaining => 'Restante';

  @override
  String get fbudTotalSpent => 'Gastado';

  @override
  String get fbudUnbudgetedHint =>
      'Gastos en categorías que no tienen límite este mes.';

  @override
  String get fbudUnbudgetedTitle => 'Gastos sin límite';

  @override
  String fbudUnbudgetedTotal(String amount) {
    return 'Gastos sin límite: $amount';
  }

  @override
  String get fbudUncategorised => 'Sin categoría';

  @override
  String get fbudUnknownCategory => 'Categoría desconocida';

  @override
  String get fbudSavingsAll => 'Todas las metas de ahorro';

  @override
  String get fsavAccountEmpty =>
      'Ninguna cuenta tiene esta moneda todavía. Agrega una en Cuentas.';

  @override
  String get fsavAccountHelp =>
      'Elige de dónde sale el dinero o adónde vuelve. Sin cuenta, solo cambia la meta.';

  @override
  String fsavAccountOption(String name, String balance) {
    return '$name, $balance';
  }

  @override
  String fsavAccountOptionUnavailable(String name) {
    return '$name, saldo no disponible';
  }

  @override
  String get fsavAchievedBadge => 'Marcada como lograda';

  @override
  String get fsavAdd => 'Nueva meta';

  @override
  String get fsavArchivedBadge => 'Archivada';

  @override
  String fsavArchivedNote(String name) {
    return '$name está archivada. El registro sigue guardado en ella.';
  }

  @override
  String get fsavAuditEmpty => 'No se ha corregido ni anulado nada.';

  @override
  String get fsavAuditHide => 'Ocultar registros corregidos y anulados';

  @override
  String fsavAuditReason(String reason) {
    return 'Motivo: $reason';
  }

  @override
  String get fsavAuditReplaced => 'Reemplazado por una corrección';

  @override
  String fsavAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count registros corregidos o anulados',
      one: 'Mostrar 1 registro corregido o anulado',
      zero: 'Mostrar registros corregidos y anulados',
    );
    return '$_temp0';
  }

  @override
  String get fsavAuditVoided => 'Eliminado (anulado)';

  @override
  String fsavBelowZero(String account, String balance) {
    return '$account quedará por debajo de cero: $balance. Aún puedes guardar.';
  }

  @override
  String get fsavCancel => 'Cancelar';

  @override
  String fsavCardActions(String name) {
    return 'Acciones de $name';
  }

  @override
  String fsavCardSpoken(String name, int percent, String saved, String target) {
    return '$name: $percent por ciento, $saved ahorrados de $target';
  }

  @override
  String fsavContribTitleAdd(String name) {
    return 'Agregar a $name';
  }

  @override
  String get fsavContribTitleEdit => 'Editar registro';

  @override
  String fsavContribTitleWithdraw(String name) {
    return 'Sacar de $name';
  }

  @override
  String get fsavContribute => 'Aportar';

  @override
  String get fsavCorrectionNote =>
      'Cambiar el monto, la cuenta o la fecha guarda una corrección. El original se conserva en el historial.';

  @override
  String get fsavDateHint => 'Sin fecha';

  @override
  String fsavDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Quedan $days días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String get fsavDeleteBody =>
      'Una meta sin registros se elimina. Una meta con registros no se puede eliminar; archívala en su lugar.';

  @override
  String get fsavDeleteConfirm => 'Eliminar meta';

  @override
  String fsavDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get fsavDueToday => 'Vence hoy';

  @override
  String get fsavEmptyBody =>
      'Una meta es un monto para el que estás ahorrando. El dinero que aportas sale de una cuenta que elijas, así ambas se mantienen al día.';

  @override
  String get fsavEmptyTitle => 'Aún no hay metas de ahorro';

  @override
  String get fsavFieldAccount => 'Cuenta';

  @override
  String fsavFieldAmount(String currency) {
    return 'Monto ($currency)';
  }

  @override
  String get fsavFieldDate => 'Fecha';

  @override
  String get fsavFieldEmoji => 'Emoji';

  @override
  String get fsavFieldName => 'Nombre de la meta';

  @override
  String get fsavFieldNote => 'Nota';

  @override
  String fsavFieldTarget(String currency) {
    return 'Monto objetivo ($currency)';
  }

  @override
  String get fsavFilterAchieved => 'Logradas';

  @override
  String get fsavFilterAll => 'Todas';

  @override
  String get fsavFilterArchived => 'Archivadas';

  @override
  String get fsavFilterEmpty => 'No hay metas en esta vista.';

  @override
  String get fsavFilterLabel => 'Mostrar metas';

  @override
  String get fsavFilterOpen => 'Abiertas';

  @override
  String get fsavFormResize => 'Ensanchar panel';

  @override
  String get fsavFormTitleEdit => 'Editar meta';

  @override
  String get fsavFormTitleNew => 'Nueva meta';

  @override
  String fsavFromAccount(String name) {
    return 'Cuenta: $name';
  }

  @override
  String get fsavHistoryEmpty => 'Aún no hay registros.';

  @override
  String get fsavHistoryError => 'No se pudo leer el historial.';

  @override
  String fsavHistorySummary(String saved, String target) {
    return 'Ahorrado $saved de $target';
  }

  @override
  String fsavHistoryTitle(String name) {
    return 'Historial de $name';
  }

  @override
  String get fsavKindContribution => 'Aporte';

  @override
  String get fsavKindWithdrawal => 'Retiro';

  @override
  String get fsavLoadError =>
      'No se pudieron leer las metas. Mejor no mostrar nada que una cifra incorrecta.';

  @override
  String get fsavLoadErrorTitle => 'No se pudieron cargar las metas de ahorro';

  @override
  String get fsavMarkAchieved => 'Marcar como lograda';

  @override
  String get fsavMarkEdited => 'Editado';

  @override
  String get fsavMarkReversal => 'Reversión';

  @override
  String get fsavMarkReversed => 'Revertido';

  @override
  String get fsavMenuArchive => 'Archivar';

  @override
  String get fsavMenuDelete => 'Eliminar meta';

  @override
  String get fsavMenuDeleteRecord => 'Eliminar';

  @override
  String get fsavMenuEdit => 'Editar';

  @override
  String get fsavMenuHistory => 'Historial';

  @override
  String get fsavMenuMarkAchieved => 'Marcar como lograda';

  @override
  String get fsavMenuReopen => 'Reabrir';

  @override
  String get fsavMenuReverse => 'Revertir (rebotado)';

  @override
  String get fsavMenuUnarchive => 'Desarchivar';

  @override
  String get fsavNameNeeded => 'Ponle un nombre a la meta.';

  @override
  String get fsavNoAccount => 'Sin cuenta';

  @override
  String get fsavNoAccountRecord => 'No se cambió ninguna cuenta';

  @override
  String get fsavOptional => 'Opcional';

  @override
  String fsavOverWithdraw(String goal) {
    return 'Esto saca más de lo que tiene $goal. Se registra, la cuenta recibe el monto completo de vuelta y la meta queda por debajo de cero.';
  }

  @override
  String fsavOverWithdrawnNote(String saved) {
    return 'Se sacó más de lo que se ahorró: $saved.';
  }

  @override
  String fsavOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Atrasada $days días',
      one: 'Atrasada 1 día',
    );
    return '$_temp0';
  }

  @override
  String fsavPercentShort(int percent) {
    return '$percent%';
  }

  @override
  String fsavPreviewAccount(String account, String change, String after) {
    return '$account: $change, saldo después $after';
  }

  @override
  String get fsavPreviewEmpty => 'Escribe un monto para ver qué cambia.';

  @override
  String fsavPreviewGoal(String goal, String change, String after) {
    return '$goal: $change, ahorrado después $after';
  }

  @override
  String get fsavPreviewNoAccount =>
      'No se indicó ninguna cuenta, así que no cambia ninguna cuenta.';

  @override
  String get fsavPreviewTitle => 'Qué cambia esto';

  @override
  String get fsavPreviewUnavailable =>
      'No se pudo leer el saldo de la cuenta, así que no se muestra el efecto en ella.';

  @override
  String get fsavReachedNote => 'Objetivo alcanzado.';

  @override
  String fsavRecordActions(String record) {
    return 'Acciones de $record';
  }

  @override
  String get fsavRecordHasReversal =>
      'Este registro tiene una reversión. Anula primero la reversión.';

  @override
  String fsavRecordLine(String date, String kind, String amount) {
    return '$date, $kind, $amount';
  }

  @override
  String fsavRemaining(String amount) {
    return 'Faltan $amount';
  }

  @override
  String fsavRequiredMonthly(String amount) {
    return 'Ahorra $amount al mes para llegar a tiempo.';
  }

  @override
  String get fsavRestore => 'Restaurar';

  @override
  String get fsavReverseAlready => 'Este registro ya fue revertido.';

  @override
  String fsavReverseBodyContribution(String amount, String goal) {
    return 'Los $amount que entraron a $goal fueron devueltos (la transferencia rebotó). Se agrega un registro opuesto vinculado; ambos se quedan en el historial y la cuenta recupera el dinero.';
  }

  @override
  String fsavReverseBodyWithdrawal(String amount, String goal) {
    return 'Los $amount que salieron de $goal no llegaron (la transferencia rebotó). Se agrega un registro opuesto vinculado; ambos se quedan en el historial.';
  }

  @override
  String get fsavReverseConfirm => 'Revertir';

  @override
  String get fsavReverseOfReversal =>
      'Una reversión no se puede revertir. Registra un aporte nuevo.';

  @override
  String get fsavReverseTitle => '¿Revertir este registro?';

  @override
  String fsavRingSpoken(int percent) {
    return '$percent por ciento del objetivo ahorrado';
  }

  @override
  String get fsavSave => 'Guardar';

  @override
  String fsavSavedOf(String saved, String target) {
    return '$saved de $target';
  }

  @override
  String fsavTargetDate(String date) {
    return 'Fecha objetivo $date';
  }

  @override
  String get fsavTitle => 'Metas de ahorro';

  @override
  String get fsavToastAchieved => 'Marcada como lograda.';

  @override
  String get fsavToastArchived => 'Meta archivada.';

  @override
  String fsavToastBelowZero(String account, String balance) {
    return '$account ahora está por debajo de cero: $balance.';
  }

  @override
  String fsavToastBoth(
      String account, String accountChange, String goal, String goalChange) {
    return 'Guardado. $account $accountChange, $goal $goalChange.';
  }

  @override
  String get fsavToastCorrected =>
      'Guardado como corrección. El original se conserva en el historial.';

  @override
  String get fsavToastDeleted => 'Meta eliminada.';

  @override
  String get fsavToastGoalCreated => 'Meta creada.';

  @override
  String fsavToastGoalOnly(String goal, String goalChange) {
    return 'Guardado. $goal $goalChange. No se cambió ninguna cuenta.';
  }

  @override
  String get fsavToastGoalSaved => 'Meta guardada.';

  @override
  String get fsavToastNoteSaved => 'Nota guardada.';

  @override
  String get fsavToastReopened => 'Meta reabierta.';

  @override
  String get fsavToastRestored => 'Registro restaurado.';

  @override
  String get fsavToastReversed => 'Reversión registrada.';

  @override
  String get fsavToastUnarchived => 'Meta desarchivada.';

  @override
  String get fsavToastVoided =>
      'Registro eliminado. Se conserva en el historial.';

  @override
  String get fsavUndoVoidReason => 'Deshecho';

  @override
  String fsavVoidBody(String amount, String goal) {
    return '$amount para $goal.\n\nEliminar anula el registro: deja de contar para la meta y la cuenta, y se queda en el historial, donde puedes restaurarlo.';
  }

  @override
  String get fsavVoidConfirm => 'Eliminar';

  @override
  String get fsavVoidReason => 'Motivo';

  @override
  String get fsavVoidTitle => '¿Eliminar este registro?';

  @override
  String get fsavWithdraw => 'Retirar';

  @override
  String get fsavWithdrawNothing => 'Aún no hay nada ahorrado que sacar.';

  @override
  String get fdebtAccountEmpty =>
      'Ninguna cuenta tiene esta moneda todavía. Agrega una en Cuentas.';

  @override
  String get fdebtAccountHelpIn =>
      'Elige la cuenta a la que entra el dinero. Sin cuenta, solo cambia la deuda.';

  @override
  String get fdebtAccountHelpOut =>
      'Elige la cuenta de la que sale el dinero. Sin cuenta, solo cambia la deuda.';

  @override
  String fdebtAccountOption(String name, String balance) {
    return '$name, $balance';
  }

  @override
  String fdebtAccountOptionUnavailable(String name) {
    return '$name, saldo no disponible';
  }

  @override
  String get fdebtAdd => 'Nueva deuda';

  @override
  String get fdebtAuditEmpty => 'No se ha corregido ni anulado nada.';

  @override
  String get fdebtAuditHide => 'Ocultar pagos corregidos y anulados';

  @override
  String fdebtAuditLine(String date, String amount) {
    return '$date, $amount';
  }

  @override
  String fdebtAuditReason(String reason) {
    return 'Motivo: $reason';
  }

  @override
  String get fdebtAuditReplaced => 'Reemplazado por una corrección';

  @override
  String fdebtAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count pagos corregidos o anulados',
      one: 'Mostrar 1 pago corregido o anulado',
      zero: 'Mostrar pagos corregidos y anulados',
    );
    return '$_temp0';
  }

  @override
  String get fdebtAuditVoided => 'Eliminado (anulado)';

  @override
  String get fdebtBackToDebts => 'Todas las deudas';

  @override
  String fdebtBarSpoken(int percent) {
    return '$percent por ciento pagado';
  }

  @override
  String fdebtBelowZero(String account, String balance) {
    return '$account quedará por debajo de cero: $balance. Aún puedes guardar.';
  }

  @override
  String get fdebtBorrowedChoice => 'Pedí prestado';

  @override
  String get fdebtCancel => 'Cancelar';

  @override
  String fdebtCardActions(String name) {
    return 'Acciones de $name';
  }

  @override
  String fdebtCardSpoken(String name, String original, String left) {
    return '$name: $original, quedan $left';
  }

  @override
  String get fdebtColAccount => 'Cuenta';

  @override
  String get fdebtColAmount => 'Monto';

  @override
  String get fdebtColDate => 'Fecha';

  @override
  String get fdebtColLeft => 'Resta después';

  @override
  String get fdebtColNote => 'Nota';

  @override
  String get fdebtCorrectionNote =>
      'Cambiar el monto, la cuenta o la fecha guarda una corrección. El original se conserva en el historial.';

  @override
  String get fdebtCurrencyLabel => 'Moneda';

  @override
  String get fdebtCurrencyLocked =>
      'La moneda no se puede cambiar una vez creada la deuda.';

  @override
  String fdebtDateLine(String date) {
    return 'Desde el $date';
  }

  @override
  String get fdebtDeleteBlocked =>
      'Una deuda con pagos no se puede eliminar. Márcala como saldada.';

  @override
  String get fdebtDeleteBody =>
      'Una deuda sin pagos se elimina. Una con pagos no se puede eliminar; márcala como saldada.';

  @override
  String get fdebtDeleteConfirm => 'Eliminar deuda';

  @override
  String fdebtDeleteTitle(String person) {
    return '¿Eliminar la deuda con $person?';
  }

  @override
  String get fdebtDirectionBorrowed => 'Dinero que pediste prestado';

  @override
  String get fdebtDirectionLent => 'Dinero que prestaste';

  @override
  String get fdebtDirectionLocked =>
      'La dirección no se puede cambiar una vez creada la deuda.';

  @override
  String get fdebtEmptyBorrowed =>
      'No pediste nada prestado. Agrega una deuda cuando pidas dinero prestado.';

  @override
  String get fdebtEmptyHint =>
      'Aún no hay deudas. Agrega una cuando prestes o pidas dinero prestado; los pagos van reduciendo lo que queda.';

  @override
  String get fdebtEmptyLent =>
      'No has prestado nada. Agrega una deuda cuando prestes dinero.';

  @override
  String get fdebtFieldAccountIn => 'Pagado a la cuenta';

  @override
  String get fdebtFieldAccountOut => 'Pagado desde la cuenta';

  @override
  String fdebtFieldAmount(String currency) {
    return 'Monto ($currency)';
  }

  @override
  String get fdebtFieldDate => 'Fecha';

  @override
  String get fdebtFieldDescription => 'Para qué fue';

  @override
  String get fdebtFieldDirection => 'Dirección';

  @override
  String get fdebtFieldNote => 'Nota';

  @override
  String get fdebtFieldPersonBorrowed => 'Prestado por';

  @override
  String get fdebtFieldPersonLent => 'Prestado a';

  @override
  String fdebtFieldRepayAmount(String currency) {
    return 'Pago ($currency)';
  }

  @override
  String get fdebtFigureLeft => 'Resta';

  @override
  String get fdebtFigureOriginal => 'Original';

  @override
  String get fdebtFigurePaid => 'Pagado';

  @override
  String get fdebtFilterAll => 'Todas';

  @override
  String get fdebtFilterLabel => 'Mostrar deudas';

  @override
  String get fdebtFilterOpen => 'Abiertas';

  @override
  String get fdebtFilterSettled => 'Saldadas';

  @override
  String get fdebtFormResize => 'Ensanchar panel';

  @override
  String get fdebtFormTitleEdit => 'Editar deuda';

  @override
  String get fdebtFormTitleNew => 'Nueva deuda';

  @override
  String get fdebtGoneBody =>
      'Puede que se haya eliminado en otro dispositivo.';

  @override
  String get fdebtGoneTitle => 'Esta deuda ya no existe';

  @override
  String get fdebtGroupBorrowed => 'Dinero que pediste prestado';

  @override
  String get fdebtGroupLent => 'Dinero que prestaste';

  @override
  String get fdebtLeft => 'resta';

  @override
  String fdebtLeftAfter(String amount) {
    return 'Restan $amount después de esto';
  }

  @override
  String get fdebtLentChoice => 'Presté';

  @override
  String get fdebtLoadError =>
      'No se pudieron leer las deudas. Mejor no mostrar nada que una cifra incorrecta.';

  @override
  String get fdebtLoadErrorTitle => 'No se pudieron cargar las deudas';

  @override
  String get fdebtMarkEdited => 'Editado';

  @override
  String get fdebtMarkReversal => 'Reversión';

  @override
  String get fdebtMarkReversed => 'Revertido';

  @override
  String get fdebtMenuDelete => 'Eliminar deuda';

  @override
  String get fdebtMenuDeletePayment => 'Eliminar';

  @override
  String get fdebtMenuEdit => 'Editar';

  @override
  String get fdebtMenuEditPayment => 'Editar';

  @override
  String get fdebtMenuReminder => 'Copiar nota de recordatorio';

  @override
  String get fdebtMenuReopen => 'Reabrir';

  @override
  String get fdebtMenuReverse => 'Revertir (rebotado)';

  @override
  String get fdebtMenuSettle => 'Marcar como saldada';

  @override
  String get fdebtNoAccount => 'Sin cuenta';

  @override
  String get fdebtNoAccountRecord => 'No se cambió ninguna cuenta';

  @override
  String get fdebtNoMoney =>
      'Agregar una deuda no mueve ninguna cuenta. Solo un pago puede hacerlo.';

  @override
  String get fdebtNoPerson => 'Sin nombre';

  @override
  String get fdebtNoneShownBorrowed =>
      'Ninguna deuda por pagar coincide con esta vista.';

  @override
  String get fdebtNoneShownLent =>
      'Ninguna deuda por cobrar coincide con esta vista.';

  @override
  String fdebtOfOriginal(String amount) {
    return 'de $amount';
  }

  @override
  String get fdebtOpen => 'Abierta';

  @override
  String get fdebtOptional => 'Opcional';

  @override
  String get fdebtOriginalBelowPaid =>
      'El monto no puede ser menor que lo que ya se pagó.';

  @override
  String fdebtOverpaidNote(String amount) {
    return 'Pagado de más por $amount.';
  }

  @override
  String get fdebtOverpayAllow =>
      'Registrarlo de todos modos como pago en exceso';

  @override
  String fdebtOverpayBlocked(String extra, String left) {
    return 'Esto es $extra más que los $left que quedan. Baja el monto o regístralo como pago en exceso.';
  }

  @override
  String fdebtPaidLine(int percent, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagos',
      one: '1 pago',
      zero: 'sin pagos',
    );
    return '$percent por ciento pagado, $_temp0';
  }

  @override
  String fdebtPaymentSpoken(String date, String amount, String left) {
    return '$date: $amount, quedan $left después';
  }

  @override
  String fdebtPreviewAccount(String account, String change, String after) {
    return '$account: $change, saldo después $after';
  }

  @override
  String get fdebtPreviewEmpty => 'Escribe un monto para ver qué cambia.';

  @override
  String get fdebtPreviewNoAccount =>
      'No se indicó ninguna cuenta, así que no cambia ninguna cuenta.';

  @override
  String fdebtPreviewRemaining(String person, String before, String after) {
    return '$person: quedan $before ahora, quedarán $after después de este pago';
  }

  @override
  String get fdebtPreviewTitle => 'Qué cambia esto';

  @override
  String get fdebtPreviewUnavailable =>
      'No se pudieron leer los saldos, así que no se muestra el efecto de este pago.';

  @override
  String fdebtRecordActions(String record) {
    return 'Acciones de $record';
  }

  @override
  String get fdebtRecordHasReversal =>
      'Este pago tiene una reversión. Anula primero la reversión.';

  @override
  String get fdebtRecordPayment => 'Registrar pago';

  @override
  String get fdebtReminderHint =>
      'Un recordatorio es una nota que se guarda en este dispositivo. No se envía nada a nadie.';

  @override
  String fdebtReminderText(String person, String amount, String date) {
    return 'Recordatorio para $person: aún se debe $amount desde el $date.';
  }

  @override
  String get fdebtRepayTitleEdit => 'Editar pago';

  @override
  String get fdebtRepayTitleNew => 'Registrar pago';

  @override
  String get fdebtRepaymentsEmpty => 'Aún no hay pagos.';

  @override
  String get fdebtRepaymentsError => 'No se pudieron leer los pagos.';

  @override
  String get fdebtRepaymentsTitle => 'Pagos';

  @override
  String get fdebtRestore => 'Restaurar';

  @override
  String get fdebtReverseAlready => 'Este pago ya fue revertido.';

  @override
  String fdebtReverseBody(String amount) {
    return 'Se pagaron $amount y no llegaron (el pago rebotó). Se agrega un registro opuesto vinculado; ambos se quedan en el historial y la deuda vuelve a crecer.';
  }

  @override
  String get fdebtReverseConfirm => 'Revertir';

  @override
  String get fdebtReverseOfReversal =>
      'Una reversión no se puede revertir. Registra un pago nuevo.';

  @override
  String get fdebtReverseTitle => '¿Revertir este pago?';

  @override
  String get fdebtSave => 'Guardar';

  @override
  String fdebtSettleBody(String left) {
    return 'Aún se deben $left. Al marcarla como saldada, deja de contarse como deuda. Los pagos se quedan en el historial.';
  }

  @override
  String get fdebtSettleConfirm => 'Marcar como saldada';

  @override
  String get fdebtSettleTitle => '¿Marcar esta deuda como saldada?';

  @override
  String get fdebtSettled => 'Saldada';

  @override
  String fdebtSettledForgiven(String left) {
    return 'Marcada como saldada con $left pendientes';
  }

  @override
  String get fdebtSortLabel => 'Ordenar por';

  @override
  String get fdebtSortLargest => 'Mayor saldo';

  @override
  String get fdebtSortNewest => 'Más recientes';

  @override
  String get fdebtSortOldest => 'Más antiguas';

  @override
  String get fdebtTitle => 'Deudas';

  @override
  String fdebtToastBelowZero(String account, String balance) {
    return '$account ahora está por debajo de cero: $balance.';
  }

  @override
  String get fdebtToastCorrected =>
      'Guardado como corrección. El original se conserva en el historial.';

  @override
  String get fdebtToastCreated => 'Deuda agregada.';

  @override
  String get fdebtToastDeleted => 'Deuda eliminada.';

  @override
  String get fdebtToastNoteSaved => 'Nota guardada.';

  @override
  String fdebtToastPaid(String amount, String account, String change) {
    return 'Pago de $amount guardado. $account $change.';
  }

  @override
  String fdebtToastPaidNoAccount(String amount) {
    return 'Pago de $amount guardado. No se cambió ninguna cuenta.';
  }

  @override
  String get fdebtToastReminderCopied => 'Nota de recordatorio copiada.';

  @override
  String get fdebtToastReopened => 'Deuda reabierta.';

  @override
  String get fdebtToastRestored => 'Pago restaurado.';

  @override
  String get fdebtToastReversed => 'Reversión registrada.';

  @override
  String get fdebtToastSaved => 'Deuda guardada.';

  @override
  String get fdebtToastSettled => 'Marcada como saldada.';

  @override
  String get fdebtToastVoided => 'Pago eliminado. Se conserva en el historial.';

  @override
  String get fdebtTotalNet => 'Posición neta';

  @override
  String get fdebtTotalOwedToYou => 'Te deben';

  @override
  String get fdebtTotalYouOwe => 'Debes';

  @override
  String fdebtTotalsSpoken(String owed, String owe, String net) {
    return 'Te deben $owed. Debes $owe. Neto $net.';
  }

  @override
  String get fdebtUndoVoidReason => 'Deshecho';

  @override
  String fdebtVoidBody(String amount) {
    return '$amount.\n\nEliminar anula el pago: deja de contar, lo que queda se recalcula con los otros pagos y se queda en el historial, donde puedes restaurarlo.';
  }

  @override
  String get fdebtVoidConfirm => 'Eliminar';

  @override
  String get fdebtVoidReason => 'Motivo';

  @override
  String get fdebtVoidTitle => '¿Eliminar este pago?';

  @override
  String get frcptAdd => 'Agregar comprobante';

  @override
  String get frcptAddPickTitle => 'Elige una foto o un PDF';

  @override
  String get frcptAllCategories => 'Todas las categorías';

  @override
  String get frcptCancel => 'Cancelar';

  @override
  String get frcptChooseError => 'No se pudieron leer las transacciones.';

  @override
  String get frcptChooseNoMatch =>
      'Ninguna transacción coincide con esa búsqueda.';

  @override
  String get frcptChooseNone =>
      'Aún no hay transacciones a las que adjuntar un comprobante.';

  @override
  String frcptChooseOption(String title, String date, String amount) {
    return '$title, $date, $amount';
  }

  @override
  String get frcptChooseSearch => 'Buscar transacciones';

  @override
  String get frcptChooseTitle => '¿A qué transacción adjuntarlo?';

  @override
  String get frcptDamaged => 'Archivo dañado';

  @override
  String get frcptDamagedHelp => 'El archivo guardado no es el que se agregó.';

  @override
  String get frcptEmptyBody =>
      'Las fotos y los PDF que adjuntas a una transacción se guardan aquí, en este dispositivo. Agrega uno o adjúntalo mientras registras una transacción.';

  @override
  String get frcptEmptyTitle => 'No hay comprobantes guardados';

  @override
  String get frcptExport => 'Exportar todos los comprobantes';

  @override
  String frcptExportFileName(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat('yyyy-MM-dd', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'comprobantes-$dateString.zip';
  }

  @override
  String get frcptExportNone =>
      'No hay archivos de comprobantes para exportar.';

  @override
  String get frcptExportTooBig =>
      'Los comprobantes son demasiado grandes para exportarlos en un solo archivo. Quita algunos o exporta un conjunto más pequeño.';

  @override
  String get frcptExporting => 'Exportando...';

  @override
  String get frcptExportingReason => 'Ya se está preparando una exportación.';

  @override
  String frcptFileLine(String size) {
    return 'Archivo: $size';
  }

  @override
  String get frcptFilterCategory => 'Categoría';

  @override
  String get frcptFilterClear => 'Borrar filtros';

  @override
  String get frcptFilterFrom => 'Desde la fecha';

  @override
  String get frcptFilterTo => 'Hasta la fecha';

  @override
  String get frcptLoadError => 'No se pudieron leer los comprobantes.';

  @override
  String get frcptLoadErrorTitle => 'No se pudieron cargar los comprobantes';

  @override
  String get frcptMenuOpen => 'Ver en tamaño completo';

  @override
  String get frcptMissing => 'Falta el archivo';

  @override
  String get frcptMissingHelp =>
      'El comprobante está registrado, pero su archivo no está en este dispositivo.';

  @override
  String get frcptNoMatchBody =>
      'Ningún comprobante coincide con la búsqueda y los filtros.';

  @override
  String get frcptNoMatchTitle => 'No hay comprobantes que coincidan';

  @override
  String get frcptNoPreview => 'Sin vista previa';

  @override
  String frcptOpen(String receipt) {
    return 'Abrir en tamaño completo: $receipt';
  }

  @override
  String get frcptPanelResize => 'Ensanchar panel';

  @override
  String get frcptPdf => 'PDF';

  @override
  String get frcptRemove => 'Quitar';

  @override
  String frcptRemoveBody(String transaction) {
    return 'El comprobante se quita de $transaction. La transacción no cambia.';
  }

  @override
  String get frcptRemoveConfirm => 'Quitar comprobante';

  @override
  String get frcptRemoveTitle => '¿Quitar este comprobante?';

  @override
  String get frcptRepair => 'Reparar';

  @override
  String get frcptRepairFailed =>
      'Se agregó el archivo, pero sigue sin coincidir.';

  @override
  String get frcptRepairPickTitle =>
      'Elige el archivo original del comprobante';

  @override
  String get frcptRepairWrongFile =>
      'Ese no es el mismo archivo. Elige la foto o el PDF original.';

  @override
  String get frcptSaveCopy => 'Guardar una copia';

  @override
  String get frcptSearch => 'Buscar comprobantes';

  @override
  String get frcptSearchClear => 'Borrar búsqueda';

  @override
  String frcptSizeBytes(String value) {
    return '$value bytes';
  }

  @override
  String frcptSizeGb(String value) {
    return '$value GB';
  }

  @override
  String frcptSizeKb(String value) {
    return '$value KB';
  }

  @override
  String frcptSizeMb(String value) {
    return '$value MB';
  }

  @override
  String frcptStorage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos de comprobantes que ocupan $size',
      one: '1 archivo de comprobante que ocupa $size',
      zero: 'Sin archivos de comprobantes',
    );
    return '$_temp0';
  }

  @override
  String get frcptStorageError => 'No se pudo leer el almacenamiento usado.';

  @override
  String frcptTileActions(String title) {
    return 'Acciones de $title';
  }

  @override
  String get frcptTileError => 'No se pudo leer';

  @override
  String frcptTileSpoken(String title, String date, String amount) {
    return '$title, $date, $amount';
  }

  @override
  String get frcptTitle => 'Comprobantes';

  @override
  String get frcptToastAdded => 'Comprobante agregado.';

  @override
  String get frcptToastCopied => 'Copia guardada.';

  @override
  String frcptToastExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se exportaron $count comprobantes.',
      one: 'Se exportó 1 comprobante.',
    );
    return '$_temp0';
  }

  @override
  String frcptToastExportedSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se exportaron $count comprobantes',
      one: 'Se exportó 1 comprobante',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other:
          '$skipped no se pudieron incluir porque sus archivos faltan o están dañados.',
      one: '1 no se pudo incluir porque su archivo falta o está dañado.',
    );
    return '$_temp0. $_temp1';
  }

  @override
  String get frcptToastRemoved => 'Comprobante quitado.';

  @override
  String get frcptToastRepaired => 'El archivo está de vuelta.';

  @override
  String get frcptTooLarge =>
      'Ese archivo pesa más de 10 MB. Elige una foto o un PDF más pequeño.';

  @override
  String get frcptTransactionChanged =>
      'Esa transacción se corrigió o eliminó. Elige su versión actual.';

  @override
  String frcptViewerCounter(int index, int total, String date) {
    return '$index de $total, $date';
  }

  @override
  String frcptViewerImage(String title) {
    return 'Comprobante de $title';
  }

  @override
  String get frcptViewerNext => 'Comprobante siguiente';

  @override
  String get frcptViewerNoPreview =>
      'Este archivo no se puede mostrar aquí. Guarda una copia para abrirlo en otra app.';

  @override
  String get frcptViewerPrevious => 'Comprobante anterior';

  @override
  String frcptViewerTitle(String title) {
    return 'Comprobante: $title';
  }

  @override
  String get frcptWrongType =>
      'Elige una foto (JPEG, PNG, WebP, HEIC) o un PDF.';

  @override
  String get fdashAddTransaction => 'Agregar transacción';

  @override
  String get fdashAllAccounts => 'Todas las cuentas';

  @override
  String fdashBarsSpoken(String income, String expense) {
    return 'Ingresos $income, gastos $expense';
  }

  @override
  String get fdashBudgetsClear => 'Ningún presupuesto requiere atención.';

  @override
  String fdashBudgetsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count más',
      one: 'y 1 más',
    );
    return '$_temp0';
  }

  @override
  String get fdashBudgetsNone =>
      'No hay presupuestos para este mes. Define límites para ver cómo vas.';

  @override
  String fdashBudgetsOverall(String state, String spent, String budgeted) {
    return '$state: gastado $spent de $budgeted';
  }

  @override
  String get fdashBudgetsTitle => 'Presupuestos';

  @override
  String get fdashBudgetsUnavailable =>
      'El estado de los presupuestos no está disponible.';

  @override
  String fdashChangeLess(int percent) {
    return 'El gasto bajó un $percent % respecto al mes pasado.';
  }

  @override
  String fdashChangeMore(int percent) {
    return 'El gasto subió un $percent % respecto al mes pasado.';
  }

  @override
  String get fdashChangeNone =>
      'No hubo gastos el mes pasado con qué comparar.';

  @override
  String get fdashChangeSame => 'Los gastos son iguales que el mes pasado.';

  @override
  String get fdashCurrencyLabel => 'Moneda';

  @override
  String get fdashDebtsNone => 'No hay deudas abiertas en esta moneda.';

  @override
  String fdashDebtsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count deudas abiertas',
      one: '1 deuda abierta',
    );
    return '$_temp0';
  }

  @override
  String get fdashDebtsTitle => 'Deudas';

  @override
  String get fdashDebtsUnavailable => 'Las deudas no están disponibles.';

  @override
  String fdashDismissAlert(String name) {
    return 'Descartar la alerta de $name';
  }

  @override
  String fdashDonutSpoken(String list) {
    return 'Gastos por categoría: $list.';
  }

  @override
  String get fdashExpense => 'Gastado';

  @override
  String fdashGoalAmounts(String saved, String target) {
    return '$saved de $target';
  }

  @override
  String fdashGoalBarSpoken(String name, int percent) {
    return '$name: $percent por ciento ahorrado';
  }

  @override
  String fdashGoalLine(String name, int percent) {
    return '$name, $percent por ciento';
  }

  @override
  String get fdashGoalsNone => 'No hay metas de ahorro abiertas.';

  @override
  String get fdashGoalsTitle => 'Metas de ahorro';

  @override
  String get fdashGoalsUnavailable =>
      'Las metas de ahorro no están disponibles.';

  @override
  String get fdashIncome => 'Ingresos';

  @override
  String fdashMonthEmpty(String month) {
    return 'No hay registros en $month.';
  }

  @override
  String fdashMonthTitle(String month) {
    return 'Resumen de $month';
  }

  @override
  String get fdashMonthUnavailable =>
      'Los totales de este mes no están disponibles.';

  @override
  String fdashMoreGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count metas más',
      one: 'y 1 meta más',
    );
    return '$_temp0';
  }

  @override
  String get fdashNet => 'Neto';

  @override
  String get fdashOther => 'Otros';

  @override
  String get fdashOwedToYou => 'Te deben';

  @override
  String fdashPercent(int percent) {
    return '$percent%';
  }

  @override
  String fdashRate(int percent) {
    return 'Ahorraste el $percent % de tus ingresos.';
  }

  @override
  String get fdashRateNone =>
      'No hay ingresos este mes, así que no hay tasa de ahorro.';

  @override
  String get fdashRecentNone => 'Aún no hay transacciones.';

  @override
  String get fdashRecentTitle => 'Transacciones recientes';

  @override
  String get fdashRecentUnavailable =>
      'Las transacciones recientes no están disponibles.';

  @override
  String fdashSliceSpoken(String name, int percent) {
    return '$name $percent por ciento';
  }

  @override
  String get fdashSpendingNone => 'No hay gastos este mes.';

  @override
  String get fdashSpendingTitle => 'Gastos por categoría';

  @override
  String get fdashSpendingUnavailable =>
      'Los gastos por categoría no están disponibles.';

  @override
  String get fdashUncategorised => 'Sin categoría';

  @override
  String get fdashUnknownCategory => 'Categoría desconocida';

  @override
  String get fdashViewBudgets => 'Ver presupuestos';

  @override
  String get fdashViewDebts => 'Ver deudas';

  @override
  String get fdashViewGoals => 'Ver metas';

  @override
  String get fdashViewTransactions => 'Todas las transacciones';

  @override
  String get fdashYouOwe => 'Debes';

  @override
  String get shubSearchLabel => 'Buscar en ajustes';

  @override
  String get shubSearchHint => 'Buscar en ajustes';

  @override
  String get shubSearchClear => 'Borrar búsqueda';

  @override
  String shubNoMatchTitle(String query) {
    return 'Ningún ajuste coincide con \"$query\"';
  }

  @override
  String get shubNoMatchBody =>
      'Prueba con una palabra más corta, como tema, copia o recordatorio.';

  @override
  String get shubNoMatchClear => 'Mostrar todos los ajustes';

  @override
  String get shubAppearanceRowTitle =>
      'Tema, color de acento y tamaño del texto';

  @override
  String get shubKeywordsAppearance =>
      'apariencia tema oscuro claro modo color acento tamaño texto fuente densidad pantalla';

  @override
  String get shubKeywordsNotifications =>
      'notificaciones alertas recordatorios horas de silencio permiso';

  @override
  String get shubKeywordsEnergy =>
      'energía zonas enfoque hora del día planificador';

  @override
  String get shubKeywordsSync =>
      'sincronización sincronizar dispositivos emparejar teléfono computadora';

  @override
  String get shubKeywordsData =>
      'datos copia de seguridad respaldo restaurar importar exportar archivo';

  @override
  String get shubMoreTitle => 'Más ajustes';

  @override
  String shubMoreBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ajustes más, como la exportación y el estado de la base de datos',
      one: '1 ajuste más, como la exportación y el estado de la base de datos',
    );
    return '$_temp0';
  }

  @override
  String get shubMoreBodyOpen =>
      'Se muestran abajo. Toca de nuevo para ocultarlos.';

  @override
  String get appearTitle => 'Apariencia';

  @override
  String get appearBack => 'Volver a Ajustes';

  @override
  String get appearIntro =>
      'Estas opciones se aplican solo a este dispositivo. El cambio se ve al instante.';

  @override
  String get appearLoading => 'Cargando tus ajustes de apariencia';

  @override
  String get appearLoadFailedTitle => 'No se pudo leer tu apariencia guardada';

  @override
  String get appearLoadFailedBody =>
      'Por ahora TaskFlow usa los valores predeterminados. Tus demás datos no se ven afectados.';

  @override
  String get appearRetry => 'Intentar de nuevo';

  @override
  String get appearThemeTitle => 'Tema';

  @override
  String get appearThemeBody => 'Claro, oscuro o el del dispositivo.';

  @override
  String get appearThemeLabel => 'Tema';

  @override
  String get appearThemeLight => 'Claro';

  @override
  String get appearThemeDark => 'Oscuro';

  @override
  String get appearThemeSystem => 'Sistema';

  @override
  String get appearDensityTitle => 'Densidad';

  @override
  String get appearDensityBody =>
      'Espaciado de filas y controles en una computadora. Los teléfonos mantienen áreas táctiles de tamaño completo. Una lista de tareas que configures tú conserva su propia densidad.';

  @override
  String get appearDensityLabel => 'Densidad';

  @override
  String get appearDensityComfortable => 'Cómoda';

  @override
  String get appearDensityCompact => 'Compacta';

  @override
  String get appearTextTitle => 'Tamaño del texto';

  @override
  String get appearTextBody =>
      'Un multiplicador sobre el tamaño de texto que ya usa tu dispositivo.';

  @override
  String get appearTextLabel => 'Tamaño del texto';

  @override
  String appearTextPercent(int percent) {
    return '$percent%';
  }

  @override
  String get appearAccentTitle => 'Color de acento';

  @override
  String get appearAccentBody =>
      'Se usa en botones, resaltados y progreso. Lo ajustamos cuando hace falta para que el texto se lea bien.';

  @override
  String get appearAccentTeal => 'Verde azulado';

  @override
  String get appearAccentCopper => 'Cobre';

  @override
  String get appearAccentNavy => 'Azul marino';

  @override
  String get appearAccentBlue => 'Azul';

  @override
  String get appearAccentGreen => 'Verde';

  @override
  String get appearAccentPurple => 'Morado';

  @override
  String get appearAccentSlate => 'Pizarra';

  @override
  String appearAccentSelected(String name) {
    return '$name, seleccionado';
  }

  @override
  String get appearAccentCustomLabel => 'Color personalizado (hex)';

  @override
  String get appearAccentCustomHint => '#B8735A';

  @override
  String get appearAccentInvalid =>
      'Usa seis dígitos hexadecimales, como #B8735A.';

  @override
  String appearAccentAdjusted(String hex) {
    return 'Ajustado a $hex para que el texto encima se lea bien.';
  }

  @override
  String get appearPreviewTitle => 'Vista previa';

  @override
  String get appearPreviewSemantic =>
      'Vista previa del tema, el tamaño de texto y el color de acento actuales';

  @override
  String get appearPreviewHeading => 'Mis tareas';

  @override
  String get appearPreviewTask => 'Planear la semana';

  @override
  String get appearPreviewPrimary => 'Principal';

  @override
  String get appearPreviewSecondary => 'Secundario';

  @override
  String get appearReset => 'Restablecer valores predeterminados';

  @override
  String get appearResetDone =>
      'La apariencia volvió a los valores predeterminados.';

  @override
  String appearSummary(String theme, String density, int percent) {
    return 'Tema: $theme. Densidad: $density. Texto: $percent%.';
  }

  @override
  String get appearPaletteTitle => 'Tema de color';

  @override
  String get appearPaletteBody =>
      'Colores y fuentes de toda la app. Claro u oscuro y el color de acento se aplican encima.';

  @override
  String get appearPaletteLabel => 'Tema de color';

  @override
  String get appearPaletteGroupRecommended => 'Recomendado';

  @override
  String get appearPaletteGroupCalm => 'Sereno';

  @override
  String get appearPaletteGroupWarm => 'Cálido';

  @override
  String get appearPaletteGroupMinimal => 'Minimalista';

  @override
  String get appearPaletteGroupBold => 'Llamativo';

  @override
  String get appearPaletteGroupPrevious => 'Aspectos anteriores';

  @override
  String get appearPaletteGroveLine =>
      'Verde perenne sobre papel cálido, con una sola señal mandarina.';

  @override
  String get appearPaletteTidewaterLine =>
      'Verde azulado sereno sobre menta, el aspecto actual.';

  @override
  String get appearPaletteClassicLine =>
      'El primer aspecto azul marino y cobre.';

  @override
  String get appearPaletteAlpineLedgerLine =>
      'Pizarra fría y azul glaciar, con una marca azafrán para hoy.';

  @override
  String get appearPaletteVelvetGraphiteLine =>
      'Grafito y gris ciruela, suave y elegante, con un toque coral.';

  @override
  String get appearPaletteEmberMossLine =>
      'Verde musgo sobre piedra cálida, con una brasa de cobre.';

  @override
  String get appearPaletteKilnLine =>
      'Arcilla terracota sobre arena, con salvia para lo hecho.';

  @override
  String get appearPaletteEtchLine =>
      'Grafito cálido y tinta, con un único acento de brasa.';

  @override
  String get appearPaletteHeroLine =>
      'Azul marino de cabina de mando y azul real, con una señal cian.';

  @override
  String appearPaletteRowLabel(String name, String character) {
    return '$name. $character';
  }

  @override
  String get appearPaletteInUse => 'En uso';

  @override
  String get appearPaletteSampleTitle => 'Hoy';

  @override
  String get appearAccentThemeDefault => 'Predeterminado del tema';

  @override
  String get kbdTitle => 'Atajos de teclado';

  @override
  String get kbdRowTitle => 'Atajos de teclado';

  @override
  String get kbdRowBody => 'Todas las combinaciones de teclas, con búsqueda.';

  @override
  String get kbdKeywords => 'atajos de teclado teclas combinaciones';

  @override
  String get kbdSearchHint => 'Buscar atajos';

  @override
  String get kbdSearchLabel => 'Buscar atajos';

  @override
  String get kbdSearchClear => 'Borrar búsqueda';

  @override
  String get kbdClose => 'Cerrar';

  @override
  String get kbdHardwareNote =>
      'Los atajos necesitan un teclado conectado a este dispositivo.';

  @override
  String kbdNoMatchTitle(String query) {
    return 'Ningún atajo coincide con \"$query\"';
  }

  @override
  String get kbdNoMatchBody =>
      'Prueba con el nombre de una tecla o una acción, como deshacer o buscar.';

  @override
  String get kbdGroupGlobal => 'En todas partes';

  @override
  String get kbdGroupList => 'Listas y detalles';

  @override
  String get kbdGroupEditor => 'Formularios y editores';

  @override
  String get kbdGroupTimer => 'Temporizador';

  @override
  String get kbdKeyCtrl => 'Ctrl';

  @override
  String get kbdKeyCmd => 'Cmd';

  @override
  String get kbdKeyShift => 'Mayús';

  @override
  String get kbdKeyAlt => 'Alt';

  @override
  String get kbdKeyEnter => 'Intro';

  @override
  String get kbdKeyEsc => 'Esc';

  @override
  String get kbdKeyDelete => 'Supr';

  @override
  String get kbdKeyBackspace => 'Retroceso';

  @override
  String get kbdKeyHome => 'Inicio';

  @override
  String get kbdKeyEnd => 'Fin';

  @override
  String get kbdKeySpace => 'Espacio';

  @override
  String kbdRowSemantic(String action, String keys) {
    return '$action: $keys';
  }

  @override
  String get kbdDescPalette => 'Abrir búsqueda y comandos';

  @override
  String get kbdDescCapture => 'Capturar una tarea rápido';

  @override
  String get kbdDescUndo => 'Deshacer la última acción';

  @override
  String get kbdDescShortcutsHelp => 'Mostrar esta lista';

  @override
  String get kbdDescEscape =>
      'Cerrar el panel, el diálogo o el editor abierto, o borrar la selección';

  @override
  String get kbdDescListNext => 'Ir a la fila siguiente';

  @override
  String get kbdDescListPrevious => 'Ir a la fila anterior';

  @override
  String get kbdDescListExtend => 'Ampliar la selección al moverte';

  @override
  String get kbdDescListFirst => 'Saltar a la primera fila';

  @override
  String get kbdDescListLast => 'Saltar a la última fila';

  @override
  String get kbdDescListToggle => 'Seleccionar o deseleccionar la fila';

  @override
  String get kbdDescListSelectAll => 'Seleccionar todas las filas';

  @override
  String get kbdDescListReorder => 'Subir o bajar la fila';

  @override
  String get kbdDescListDelete => 'Eliminar la fila o la selección';

  @override
  String get kbdDescDetailEdit => 'Editar la tarea abierta';

  @override
  String get kbdDescDetailComplete => 'Completar o reabrir la tarea abierta';

  @override
  String get kbdDescDetailResize =>
      'Cambiar el tamaño del panel de la tarea, cuando su borde tiene el foco';

  @override
  String get kbdDescReceiptStep =>
      'Mostrar el comprobante anterior o el siguiente';

  @override
  String get kbdDescGanttBar =>
      'En una barra de la línea de tiempo: Alt e Izquierda o Derecha mueven su primer día, Mayús e Izquierda o Derecha su último día (Izquierda o Derecha solas mueven toda la barra)';

  @override
  String get kbdDescWhiteboardUndo => 'Pizarra: deshacer';

  @override
  String get kbdDescWhiteboardRedo => 'Pizarra: rehacer';

  @override
  String get kbdDescWhiteboardDuplicate => 'Pizarra: duplicar la selección';

  @override
  String get kbdDescFormSave => 'Guardar el formulario';

  @override
  String get kbdDescNoteLink => 'Agregar un enlace en la nota';

  @override
  String get kbdDescNoteSave => 'Guardar una versión de la nota';

  @override
  String get kbdDescKeypadDigits => 'Escribir dígitos en el teclado de montos';

  @override
  String get kbdDescKeypadDecimal => 'Escribir el punto decimal';

  @override
  String get kbdDescKeypadBackspace => 'Quitar el último dígito';

  @override
  String get kbdDescKeypadClear => 'Borrar el monto';

  @override
  String get kbdDescPaletteMove => 'Búsqueda: moverse por los resultados';

  @override
  String get kbdDescPaletteFilter => 'Búsqueda: cambiar el tipo de resultado';

  @override
  String get kbdDescPaletteOpen => 'Búsqueda: abrir el resultado seleccionado';

  @override
  String get kbdDescPaletteComplete =>
      'Búsqueda: completar la tarea seleccionada';

  @override
  String get kbdDescInboxToday => 'Bandeja: vence hoy';

  @override
  String get kbdDescInboxTomorrow => 'Bandeja: vence mañana';

  @override
  String get kbdDescInboxDate => 'Bandeja: elegir una fecha de vencimiento';

  @override
  String get kbdDescInboxProject => 'Bandeja: elegir un proyecto';

  @override
  String get kbdDescInboxPriority =>
      'Bandeja: definir la prioridad, de 1 (la más alta) a 5';

  @override
  String get kbdDescInboxSomeday => 'Bandeja: mover a Algún día';

  @override
  String get kbdDescInboxComplete => 'Bandeja: completar';

  @override
  String get kbdDescInboxOpen => 'Bandeja: abrir la tarea';

  @override
  String get kbdDescInboxSort =>
      'Bandeja: abrir el panel de clasificación de la fila';

  @override
  String get kbdDescRitualStep => 'Ritual diario: paso anterior o siguiente';

  @override
  String get helpTitle => 'Ayuda';

  @override
  String get helpRowTitle => 'Temas de ayuda';

  @override
  String get helpRowBody => 'Cómo funciona cada parte de TaskFlow.';

  @override
  String get helpKeywords =>
      'ayuda guía cómo temas manual preguntas frecuentes';

  @override
  String get helpBack => 'Volver a Ajustes';

  @override
  String get helpBackToTopics => 'Todos los temas';

  @override
  String get helpSearchHint => 'Buscar en la ayuda';

  @override
  String get helpSearchLabel => 'Buscar en la ayuda';

  @override
  String get helpSearchClear => 'Borrar búsqueda';

  @override
  String helpNoMatchTitle(String query) {
    return 'Ningún tema de ayuda coincide con \"$query\"';
  }

  @override
  String get helpNoMatchBody =>
      'Prueba con una sola palabra, como copia, recordatorio o hábito.';

  @override
  String get helpNoMatchClear => 'Mostrar todos los temas';

  @override
  String get helpListLabel => 'Temas de ayuda';

  @override
  String helpOpenScreen(String screen) {
    return 'Abrir $screen';
  }

  @override
  String helpVersionLine(String version, String build) {
    return 'Versión $version, compilación $build';
  }

  @override
  String get helpVersionUnavailable =>
      'La información de la versión no está disponible.';

  @override
  String get helpShortcutsTitle => 'Atajos de teclado';

  @override
  String get helpShortcutsBody =>
      'Todas las combinaciones de teclas que entiende la app, agrupadas según dónde funcionan.';

  @override
  String get helpShortcutsOpen => 'Mostrar los atajos';

  @override
  String get helpGroupStart => 'Primeros pasos';

  @override
  String get helpGroupTasks => 'Tareas y planificación';

  @override
  String get helpGroupLife => 'Hábitos, metas y bienestar';

  @override
  String get helpGroupNotes => 'Notas';

  @override
  String get helpGroupMoney => 'Dinero';

  @override
  String get helpGroupData => 'Tus datos y ajustes';

  @override
  String get helpTopicLocalTitle => 'Dónde viven tus datos';

  @override
  String get helpTopicLocalBody =>
      'Todo lo que escribes se guarda en una base de datos en este dispositivo. TaskFlow funciona sin conexión a internet y no se envía nada a ningún lado a menos que actives la sincronización tú mismo. Haz copias de seguridad desde Ajustes para que perder un dispositivo no signifique perder tu trabajo.';

  @override
  String get helpTopicTodayTitle => 'Hoy';

  @override
  String get helpTopicTodayBody =>
      'Hoy reúne lo que vence ahora, lo que está atrasado y lo que planeaste para el día. Completa una tarea con la casilla, ábrela para ver sus detalles y deja que la lista se acorte a medida que avanza el día.';

  @override
  String get helpTopicCaptureTitle => 'Captura rápida';

  @override
  String get helpTopicCaptureBody =>
      'Pulsa Ctrl+N, o usa el botón Nuevo, para agregar una tarea en unos segundos. Escribe el título y, si quieres, palabras como una fecha o una prioridad; las fichas bajo el campo muestran lo que se entendió. Las tareas nuevas sin proyecto llegan a la Bandeja de entrada.';

  @override
  String get helpTopicSearchTitle => 'Búsqueda y comandos';

  @override
  String get helpTopicSearchBody =>
      'Pulsa Ctrl+K para buscar tareas, notas y proyectos, y para ejecutar comandos como cambiar el tema o abrir una pantalla. En un teléfono, usa el botón de búsqueda de la barra inferior.';

  @override
  String get helpTopicTasksTitle => 'Tareas: lista, tablero y tabla';

  @override
  String get helpTopicTasksBody =>
      'Las tareas se pueden ver como lista, como tablero con columnas por estado o como tabla que puedes editar directamente. Los filtros, el orden y la agrupación se recuerdan para la próxima vez. Selecciona varias filas para cambiarlas juntas y usa Deshacer si te arrepientes.';

  @override
  String get helpTopicProjectsTitle => 'Proyectos, áreas y etiquetas';

  @override
  String get helpTopicProjectsBody =>
      'Los proyectos agrupan tareas que pertenecen a un mismo resultado; las áreas agrupan proyectos por parte de tu vida; las etiquetas cruzan ambos. Abre un proyecto para ver sus tareas y su progreso, y gestiona las etiquetas desde la página Etiquetas.';

  @override
  String get helpTopicRepeatTitle => 'Tareas repetitivas y recordatorios';

  @override
  String get helpTopicRepeatBody =>
      'Dale a una tarea una regla de repetición y cada repetición aparece cuando le toca; si detienes la regla, se conserva la tarea que ya tienes. Los recordatorios suenan a la hora que definas, con horas de silencio y un adelanto predeterminado en los ajustes de notificaciones.';

  @override
  String get helpTopicCalendarTitle => 'Calendario y plan diario';

  @override
  String get helpTopicCalendarBody =>
      'El calendario muestra tus tareas por semana o por mes. El plan diario organiza un día en bloques de tiempo, y las zonas de energía le dicen al planificador cuándo rindes mejor en trabajo concentrado.';

  @override
  String get helpTopicFocusTitle => 'Temporizador de enfoque';

  @override
  String get helpTopicFocusBody =>
      'Inicia una sesión de enfoque en una tarea, trabaja durante la fase y toma el descanso. Las sesiones se guardan en el historial de enfoque, y un pequeño temporizador sigue visible mientras te mueves por la app.';

  @override
  String get helpTopicHabitsTitle => 'Hábitos y rutina';

  @override
  String get helpTopicHabitsBody =>
      'Sigue tus hábitos con rachas y retos, y recorre una rutina diaria en orden. Marca un hábito cada día que lo hagas; un día omitido se registra como omisión, no como un fallo.';

  @override
  String get helpTopicWellnessTitle => 'Bienestar';

  @override
  String get helpTopicWellnessBody =>
      'Registra tu ánimo, sueño, gratitud, agua y pasos, y lee el informe semanal que los pone lado a lado. Los registros se quedan en tu dispositivo como todo lo demás.';

  @override
  String get helpTopicGoalsTitle => 'Metas e hitos';

  @override
  String get helpTopicGoalsBody =>
      'Las metas contienen resultados clave que puedes medir; los hitos marcan las fechas importantes en el camino. La revisión semanal te ayuda a mirar atrás en la semana y a elegir lo que sigue.';

  @override
  String get helpTopicNotesTitle => 'Notas y lista de lectura';

  @override
  String get helpTopicNotesBody =>
      'Las notas pueden enlazarse con tareas y entre sí, y conservan versiones anteriores que puedes restaurar. La lista de lectura guarda los artículos y libros que quieres leer.';

  @override
  String get helpTopicFinanceTitle => 'Finanzas';

  @override
  String get helpTopicFinanceBody =>
      'Registra cuentas, transacciones y transferencias, define presupuestos, ahorra para metas y lleva el control de deudas. Un monto registrado nunca se edita en silencio: lo corriges, lo revierte o lo anulas, y el historial muestra lo que pasó.';

  @override
  String get helpTopicBackupTitle =>
      'Copias de seguridad y traslado de tus datos';

  @override
  String get helpTopicBackupBody =>
      'Haz una copia ahora, activa las copias automáticas, exporta una copia a un lugar que elijas y restaura desde una copia después de revisar lo que contiene. Restaurar hace primero una copia de seguridad de tus datos actuales.';

  @override
  String get helpTopicSyncTitle => 'Sincronizar dispositivos';

  @override
  String get helpTopicSyncBody =>
      'Empareja este dispositivo con otro para mantener los mismos datos en ambos. El emparejamiento y el estado de cada dispositivo están en la página Sincronización.';

  @override
  String get helpTopicAppearanceTitle => 'Apariencia';

  @override
  String get helpTopicAppearanceBody =>
      'Elige claro, oscuro o el del dispositivo, espaciado cómodo o compacto, el tamaño del texto y un color de acento. Estas opciones se aplican solo a este dispositivo.';

  @override
  String get dbhTitle => 'Estado de la base de datos';

  @override
  String get dbhBack => 'Volver a Ajustes';

  @override
  String get dbhRowTitle => 'Estado de la base de datos';

  @override
  String get dbhRowBody => 'Tamaño, contenido y revisión de daños';

  @override
  String get dbhKeywords =>
      'base de datos estado integridad revisión daño compactar tamaño almacenamiento filas diagnóstico';

  @override
  String get dbhIntro =>
      'Un vistazo al archivo que guarda tus datos. Nada en esta página cambia tus tareas, notas o montos.';

  @override
  String get dbhHelpTitle => 'Estado de la base de datos';

  @override
  String get dbhHelpBody =>
      'El estado de la base de datos muestra cuánto hay guardado, revisa si el archivo tiene daños y, cuando es seguro, lo compacta. Haz una copia primero si la revisión informa un problema.';

  @override
  String get dbhRetry => 'Intentar de nuevo';

  @override
  String get dbhOverviewTitle => 'Esta base de datos';

  @override
  String dbhSchemaLine(int version) {
    return 'Versión de la base de datos $version';
  }

  @override
  String dbhSizeLine(String size) {
    return 'Tamaño del archivo: $size';
  }

  @override
  String get dbhSizeUnknown => 'Tamaño del archivo: desconocido';

  @override
  String get dbhOverviewFailedTitle =>
      'No se pudieron leer los detalles de la base de datos';

  @override
  String get dbhOverviewFailedBody =>
      'Inténtalo de nuevo. Si sigue pasando, haz una copia de tus datos desde Datos y copias de seguridad.';

  @override
  String get dbhContentsTitle => 'Qué hay guardado';

  @override
  String get dbhContentsLoading => 'Contando lo que hay guardado';

  @override
  String get dbhContentsEmpty => 'Aún no hay nada guardado.';

  @override
  String dbhContentsRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String dbhContentsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos eliminados conservados para la sincronización',
      one: '1 elemento eliminado conservado para la sincronización',
    );
    return '$_temp0';
  }

  @override
  String get dbhContentsFailedTitle => 'No se pudo contar lo que hay guardado';

  @override
  String get dbhContentsFailedBody =>
      'Inténtalo de nuevo. El resto de esta página sigue funcionando.';

  @override
  String get dbhGroupTasks => 'Tareas';

  @override
  String get dbhGroupOrganise => 'Proyectos, áreas y metas';

  @override
  String get dbhGroupTime => 'Enfoque y planificación';

  @override
  String get dbhGroupHabits => 'Hábitos y rutina';

  @override
  String get dbhGroupWellness => 'Bienestar';

  @override
  String get dbhGroupNotes => 'Notas y lectura';

  @override
  String get dbhGroupMoney => 'Dinero y comprobantes';

  @override
  String get dbhGroupSystem => 'Registros de ajustes y sincronización';

  @override
  String get dbhGroupOther => 'Otros';

  @override
  String get dbhBackupTitle => 'Copia de seguridad';

  @override
  String get dbhBackupNow => 'Copiar ahora';

  @override
  String get dbhBackupBusy => 'Haciendo la copia';

  @override
  String get dbhBackupDone => 'Se hizo la copia de seguridad.';

  @override
  String get dbhBackupFailed =>
      'No se pudo hacer la copia. Comprueba que haya espacio libre e inténtalo de nuevo.';

  @override
  String get dbhBackupStatusFailedTitle =>
      'No se pudo consultar la última copia';

  @override
  String get dbhCheckTitle => 'Revisar daños';

  @override
  String get dbhCheckBody =>
      'Examina todo el archivo en busca de daños y de elementos que apuntan a algo que ya no existe. Puede tardar un rato en una base de datos grande.';

  @override
  String get dbhCheckRun => 'Ejecutar la revisión';

  @override
  String get dbhCheckRunAgain => 'Ejecutar la revisión otra vez';

  @override
  String dbhCheckRunning(int done, int total) {
    return 'Revisando, paso $done de $total';
  }

  @override
  String get dbhCheckBusyLabel => 'Revisando la base de datos';

  @override
  String get dbhCheckHealthy => 'No se encontraron problemas.';

  @override
  String dbhCheckStructure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'El archivo tiene $count problemas.',
      one: 'El archivo tiene 1 problema.',
    );
    return '$_temp0 Haz una copia de tus datos ahora y luego reinicia TaskFlow. Si el problema continúa, restaura desde una copia.';
  }

  @override
  String dbhCheckLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos apuntan a algo que ya no existe.',
      one: '1 elemento apunta a algo que ya no existe.',
    );
    return '$_temp0';
  }

  @override
  String dbhCheckLinksIn(String groups) {
    return 'Afectados: $groups';
  }

  @override
  String get dbhCheckLinksAdvice =>
      'TaskFlow sigue funcionando, pero es posible que estos elementos no aparezcan. Haz una copia de tus datos ahora.';

  @override
  String get dbhCheckFailedTitle => 'La revisión no pudo terminar';

  @override
  String get dbhCheckFailedBody =>
      'Inténtalo de nuevo. Si sigue fallando, el archivo puede estar dañado, así que haz una copia de tus datos.';

  @override
  String get dbhCompactTitle => 'Compactar el archivo';

  @override
  String get dbhCompactBody =>
      'Recupera el espacio que dejaron los elementos eliminados. Tus datos no cambian. Solo se ofrece después de una revisión sin problemas.';

  @override
  String get dbhCompactRun => 'Compactar ahora';

  @override
  String get dbhCompactNeedsCheck => 'Primero ejecuta la revisión.';

  @override
  String get dbhCompactProblems =>
      'No se ofrece mientras la revisión informe problemas.';

  @override
  String get dbhCompactBusy =>
      'Hay una copia, importación o restauración en curso.';

  @override
  String get dbhCompactConfirmTitle => '¿Compactar la base de datos?';

  @override
  String get dbhCompactConfirmBody =>
      'Esto reescribe el archivo de la base de datos y necesita casi tanto espacio libre como el propio archivo. Mantén TaskFlow abierto hasta que termine.';

  @override
  String get dbhCompactConfirm => 'Compactar';

  @override
  String get dbhCompactCancel => 'Cancelar';

  @override
  String get dbhCompactRunning => 'Compactando la base de datos';

  @override
  String get dbhCompactDone => 'La base de datos se compactó.';

  @override
  String get dbhCompactFailed =>
      'No se pudo compactar la base de datos. No se cambió nada.';

  @override
  String get aboutTitle => 'Acerca de TaskFlow';

  @override
  String get aboutBack => 'Volver a Ajustes';

  @override
  String get aboutRowTitle => 'Acerca de TaskFlow';

  @override
  String get aboutRowBody => 'Versión, licencias y diagnóstico';

  @override
  String get aboutKeywords =>
      'acerca versión compilación licencias créditos diagnóstico actualizaciones plataforma';

  @override
  String get aboutVersion => 'Versión';

  @override
  String get aboutBuild => 'Compilación';

  @override
  String get aboutPlatform => 'Plataforma';

  @override
  String get aboutSchema => 'Versión de la base de datos';

  @override
  String get aboutUnavailable => 'No disponible';

  @override
  String get aboutOsWindows => 'Windows';

  @override
  String get aboutOsLinux => 'Linux';

  @override
  String get aboutOsMac => 'macOS';

  @override
  String get aboutOsAndroid => 'Android';

  @override
  String get aboutOsOther => 'Otro';

  @override
  String get aboutLoadFailedTitle =>
      'No se pudieron leer los detalles de la versión';

  @override
  String get aboutLoadFailedBody =>
      'Inténtalo de nuevo. El resto de esta página sigue funcionando.';

  @override
  String get aboutRetry => 'Intentar de nuevo';

  @override
  String get aboutUpdatesTitle => 'Actualizaciones';

  @override
  String get aboutUpdatesDesktop =>
      'TaskFlow para Windows se instala con su paquete instalador. Comprobar pregunta a la página de versiones si hay una versión más nueva. No se descarga nada a menos que tú lo elijas.';

  @override
  String get aboutUpdatesAndroid =>
      'TaskFlow para Android se instala desde un archivo APK. Comprobar pregunta a la página de versiones si hay una versión más nueva. No se descarga nada a menos que tú lo elijas.';

  @override
  String get aboutUpdatesCheck => 'Buscar actualizaciones';

  @override
  String get aboutLicencesTitle => 'Licencias';

  @override
  String get aboutLicencesBody =>
      'El software de código abierto y las fuentes con los que está hecho TaskFlow.';

  @override
  String get aboutLicencesOpen => 'Ver licencias';

  @override
  String get aboutCredits =>
      'Fuentes: Inter, Tinos, Newsreader, Figtree, Fraunces, Instrument Sans, Sora, Big Shoulders Display, Noto Naskh Arabic, bajo la licencia SIL Open Font License 1.1.';

  @override
  String get aboutDiagTitle => 'Diagnóstico';

  @override
  String get aboutDiagBody =>
      'Copia la versión, la plataforma y los detalles de la base de datos para que puedas compartirlos al pedir ayuda. No contiene ninguna de tus tareas, notas ni montos.';

  @override
  String get aboutDiagCopy => 'Copiar diagnóstico';

  @override
  String get aboutDiagCopied => 'Diagnóstico copiado.';

  @override
  String get aboutDiagFailed => 'No se pudo copiar el diagnóstico.';

  @override
  String aboutDiagText(String version, String build, String platform,
      String schema, String size) {
    return 'TaskFlow $version (compilación $build)\nPlataforma: $platform\nVersión de la base de datos: $schema\nTamaño de la base de datos: $size';
  }

  @override
  String get sysstMigratingTitle => 'Preparando tus datos';

  @override
  String get sysstMigratingBody =>
      'TaskFlow está actualizando tus datos. Esto puede tardar un minuto. Mantén la app abierta.';

  @override
  String get sysstMigratingLabel => 'Abriendo la base de datos';

  @override
  String get sysstCorruptTitle => 'TaskFlow no puede leer su base de datos';

  @override
  String get sysstCorruptBody =>
      'El archivo de la base de datos parece dañado. No se ha eliminado nada. Puedes restaurar tus datos desde una copia de seguridad, o empezar con una base de datos vacía y dejar el archivo dañado aparte.';

  @override
  String sysstBackupsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se encontraron $count copias en la carpeta de copias.',
      one: 'Se encontró 1 copia en la carpeta de copias.',
      zero: 'No se encontraron copias en la carpeta de copias.',
    );
    return '$_temp0';
  }

  @override
  String get sysstBackupsUnknown => 'No se pudo leer la carpeta de copias.';

  @override
  String get sysstRestoreAction => 'Restaurar desde una copia de seguridad';

  @override
  String get sysstRestoreHint =>
      'Aparta el archivo dañado y luego abre Datos y copias de seguridad para que elijas una copia.';

  @override
  String get sysstFreshAction => 'Empezar con una base de datos vacía';

  @override
  String get sysstFreshConfirmTitle => '¿Empezar con una base de datos vacía?';

  @override
  String get sysstFreshConfirmBody =>
      'El archivo dañado se conserva junto a la nueva base de datos, no se elimina. Todo lo que no esté en una copia de seguridad queda solo en ese archivo.';

  @override
  String get sysstFreshConfirm => 'Empezar vacía';

  @override
  String get sysstCancel => 'Cancelar';

  @override
  String get sysstRetry => 'Intentar de nuevo';

  @override
  String get sysstRecovering => 'Apartando el archivo dañado';

  @override
  String get sysstRecoverFailed =>
      'No se pudo mover el archivo dañado. Cierra cualquier otra copia de TaskFlow e inténtalo de nuevo.';

  @override
  String get sysstFullTitle =>
      'Este dispositivo se quedó sin espacio de almacenamiento';

  @override
  String get sysstFullBody =>
      'TaskFlow no puede abrir ni guardar datos hasta que haya espacio libre. Libera espacio e inténtalo de nuevo.';

  @override
  String get sysstFullBannerTitle => 'No se pueden guardar los cambios';

  @override
  String get sysstFullBannerBody =>
      'Este dispositivo se quedó sin espacio de almacenamiento, así que TaskFlow no puede guardar nada ahora. Libera espacio y vuelve a comprobar.';

  @override
  String get sysstFullCheck => 'Comprobar de nuevo';

  @override
  String get sysstFullStill =>
      'Todavía no hay espacio para guardar. Libera espacio y vuelve a comprobar.';

  @override
  String get sysstFullOk => 'Ya se puede guardar otra vez.';

  @override
  String get sysstFullHealth => 'Estado de la base de datos';

  @override
  String get exportTitle => 'Exportar tus datos';

  @override
  String get exportIntro =>
      'Guarda una copia de tus datos como archivo. Nada sale de este dispositivo a menos que elijas dónde guardarlo.';

  @override
  String exportLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Última exportación: $dateString';
  }

  @override
  String get exportRowTitle => 'Exportar tus datos';

  @override
  String get exportRowBody =>
      'Guarda una copia como JSON, archivo de calendario u hojas de cálculo';

  @override
  String get exportOverviewLoading => 'Revisando qué puedes exportar';

  @override
  String get exportOverviewErrorTitle => 'No se pudieron revisar tus datos';

  @override
  String get exportOverviewErrorBody =>
      'No se cambió nada. Inténtalo de nuevo.';

  @override
  String get exportRetry => 'Intentar de nuevo';

  @override
  String get exportEmptyTitle => 'Aún no hay nada que exportar';

  @override
  String get exportEmptyBody =>
      'Agrega algunas tareas, notas o registros y vuelve.';

  @override
  String get exportSectionEverything => 'Todo';

  @override
  String get exportSectionCalendar => 'Calendario';

  @override
  String get exportSectionSpreadsheets => 'Hojas de cálculo';

  @override
  String get exportJsonTitle => 'Todos tus datos';

  @override
  String get exportJsonBody =>
      'Cada tarea, proyecto, hábito, nota y registro de dinero en un solo archivo, como una copia que puedes conservar. Los elementos eliminados no se incluyen.';

  @override
  String get exportJsonIncludeDeleted => 'Incluir elementos eliminados';

  @override
  String get exportButtonJson => 'Exportar todos los datos';

  @override
  String get exportIcsTitle => 'Agenda';

  @override
  String get exportIcsBody =>
      'Tareas programadas, bloques de tiempo y fechas de vencimiento como eventos de calendario, para cualquier app de calendario. Las horas se escriben como hora local del reloj, así que se quedan en la misma hora donde las abras.';

  @override
  String exportIcsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eventos',
      one: '1 evento',
    );
    return '$_temp0';
  }

  @override
  String get exportIcsDueWord => 'Vence';

  @override
  String get exportButtonIcs => 'Exportar agenda';

  @override
  String get exportCsvIntro =>
      'Un archivo por tipo de registro, para abrirlo en una hoja de cálculo. El texto que empieza con = + - o @ se guarda con un apóstrofo al inicio para que la hoja de cálculo lo muestre como texto y nunca lo ejecute.';

  @override
  String get exportCsvBom =>
      'Agregar una marca de orden de bytes (ayuda a Excel a mostrar acentos y otros alfabetos)';

  @override
  String get exportCsvTasks => 'Tareas';

  @override
  String get exportCsvProjects => 'Proyectos';

  @override
  String get exportCsvHabits => 'Hábitos';

  @override
  String get exportCsvNotes => 'Notas';

  @override
  String get exportCsvTransactions => 'Registros de dinero';

  @override
  String exportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String exportButtonCsv(String name) {
    return 'Exportar $name';
  }

  @override
  String get exportBusyReason => 'Hay otra exportación o copia en curso';

  @override
  String get exportNothingReason => 'No hay nada que exportar';

  @override
  String exportRunningTitle(String name) {
    return 'Exportando: $name';
  }

  @override
  String get exportStarting => 'Iniciando';

  @override
  String exportProgressCaption(int done, int total) {
    return 'Paso $done de $total';
  }

  @override
  String get exportSavingCaption => 'Elige dónde guardar el archivo';

  @override
  String get exportCancel => 'Cancelar exportación';

  @override
  String exportSaved(String fileName, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return 'Se guardó $fileName con $_temp0.';
  }

  @override
  String get exportCancelledNotice =>
      'Exportación cancelada. No se escribió ningún archivo.';

  @override
  String get exportNothingNotice =>
      'No había nada que exportar, así que no se escribió ningún archivo.';

  @override
  String get exportFailedNotice =>
      'La exportación no terminó y no se escribió ningún archivo. Inténtalo de nuevo.';

  @override
  String onboardStepOf(int step, int total) {
    return 'Paso $step de $total';
  }

  @override
  String onboardChoicesMade(int made, int total) {
    return '$made de $total elecciones hechas';
  }

  @override
  String get onboardLookTitle => 'Elige un aspecto';

  @override
  String get onboardLookBody =>
      'TaskFlow cambia en cuanto eliges uno. Todos los temas están en Ajustes, en Apariencia.';

  @override
  String get onboardSkip => 'Omitir configuración';

  @override
  String get onboardSkipTitle => '¿Omitir la configuración?';

  @override
  String get onboardSkipBody =>
      'Todo se sigue mostrando y no se agrega nada. Puedes cambiarlo cuando quieras en Ajustes, en Módulos y configuración.';

  @override
  String get onboardSkipConfirm => 'Omitir configuración';

  @override
  String get onboardBack => 'Atrás';

  @override
  String get onboardNext => 'Siguiente';

  @override
  String get onboardFinish => 'Terminar';

  @override
  String get onboardWorking => 'Configurando';

  @override
  String get onboardRestore => 'Mejor restaurar desde una copia de seguridad';

  @override
  String get onboardWelcomeTitle => 'Te damos la bienvenida a TaskFlow';

  @override
  String get onboardWelcomeBody =>
      'Tareas, tiempo, hábitos, notas y dinero en una sola app, guardados en tus dispositivos. Tres elecciones rápidas la configuran; puedes cambiarlas todas después.';

  @override
  String get onboardFocusTitle => '¿Para qué lo vas a usar?';

  @override
  String get onboardFocusWork => 'Trabajo';

  @override
  String get onboardFocusWorkHint =>
      'Proyectos, un calendario, sesiones de enfoque y análisis';

  @override
  String get onboardFocusPersonal => 'Personal';

  @override
  String get onboardFocusPersonalHint =>
      'Hábitos, notas, dinero y un calendario';

  @override
  String get onboardFocusStudy => 'Estudio';

  @override
  String get onboardFocusStudyHint =>
      'Un calendario, hábitos, sesiones de enfoque y notas';

  @override
  String get onboardModulesTitle => 'Elige qué mostrar';

  @override
  String get onboardModulesBody =>
      'Muestra en el menú solo las partes de TaskFlow que quieras. Ocultar una parte nunca elimina nada.';

  @override
  String get onboardModulesAlways =>
      'Hoy, Tareas y Ajustes siempre se muestran.';

  @override
  String get onboardModuleInbox =>
      'Captura rápida y tareas esperando ser clasificadas';

  @override
  String get onboardModuleCalendar =>
      'Vistas de semana y mes, el plan diario y las zonas de energía';

  @override
  String get onboardModuleProjects => 'Proyectos, áreas, etiquetas e hitos';

  @override
  String get onboardModuleHabits => 'Hábitos, rutina diaria, metas y bienestar';

  @override
  String get onboardModuleFocus =>
      'Temporizador, sesiones de enfoque e historial';

  @override
  String get onboardModuleNotes =>
      'Notas, carpetas, plantillas y la lista de lectura';

  @override
  String get onboardModuleFinance =>
      'Cuentas, transacciones, presupuestos, ahorros y deudas';

  @override
  String get onboardModuleAnalytics =>
      'Gráficos de tus tareas, tu tiempo y tus hábitos';

  @override
  String get onboardModuleAutomations => 'Reglas que actúan cuando algo sucede';

  @override
  String get onboardReadyTitle => 'Todo listo';

  @override
  String onboardReadySummary(int shown, int total) {
    return 'Se muestran $shown de $total módulos.';
  }

  @override
  String get onboardReadyChangeLater =>
      'Cámbialo cuando quieras en Ajustes, en Módulos y configuración.';

  @override
  String get onboardSampleTitle => 'Datos de ejemplo';

  @override
  String get onboardSampleBody =>
      'Agrega un pequeño proyecto de ejemplo con unas cuantas tareas para que explores. Puedes quitarlo con un botón.';

  @override
  String get onboardSampleToggle => 'Agregar datos de ejemplo';

  @override
  String get onboardSampleProject => 'Ejemplo: primeros pasos';

  @override
  String get onboardSampleTask1 =>
      'Marca esta tarea como hecha para ver cómo funciona completar';

  @override
  String get onboardSampleTask2 => 'Agrega una tarea tuya con el botón Nuevo';

  @override
  String get onboardSampleTask3 => 'Abre una tarea para ver sus detalles';

  @override
  String get onboardSampleTask4 => 'Esta es de prioridad alta';

  @override
  String get onboardSampleTask5 =>
      'Quita los datos de ejemplo cuando termines de explorar';

  @override
  String get onboardFailed =>
      'La configuración no terminó y no se cambió nada. Inténtalo de nuevo.';

  @override
  String get onboardDemoBanner => 'Estás viendo datos de ejemplo.';

  @override
  String get onboardDemoRemove => 'Quitar datos de ejemplo';

  @override
  String get onboardDemoDismiss => 'Descartar';

  @override
  String get modulesSectionTitle => 'Módulos';

  @override
  String get modulesRowTitle => 'Módulos y configuración';

  @override
  String get modulesRowBody =>
      'Muestra u oculta partes de la app, quita los datos de ejemplo o vuelve a ejecutar la configuración';

  @override
  String get modulesTitle => 'Módulos y configuración';

  @override
  String get modulesIntro =>
      'Elige qué partes de TaskFlow aparecen en el menú.';

  @override
  String get modulesDataSafe =>
      'Ocultar un módulo nunca elimina sus datos. Vuelve a mostrarlo y todo sigue ahí.';

  @override
  String get modulesLoading => 'Cargando tu elección';

  @override
  String get modulesErrorTitle => 'No se pudo cargar tu elección';

  @override
  String get modulesErrorBody => 'Todo se sigue mostrando. Inténtalo de nuevo.';

  @override
  String get modulesRetry => 'Intentar de nuevo';

  @override
  String get modulesSaveFailed =>
      'No se pudo guardar ese cambio. No se cambió nada.';

  @override
  String get modulesSampleTitle => 'Datos de ejemplo';

  @override
  String modulesSampleBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hay $count tareas de ejemplo en tus listas.',
      one: 'Hay 1 tarea de ejemplo en tus listas.',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveButton => 'Quitar datos de ejemplo';

  @override
  String get modulesSampleRemoveTitle => '¿Quitar los datos de ejemplo?';

  @override
  String get modulesSampleRemoveBody =>
      'Solo se quitan las tareas de ejemplo y el proyecto de ejemplo si está vacío. Lo que hayas agregado se queda.';

  @override
  String get modulesSampleRemoveConfirm => 'Quitar';

  @override
  String modulesSampleRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se quitaron $count tareas de ejemplo.',
      one: 'Se quitó 1 tarea de ejemplo.',
      zero: 'No quedaban tareas de ejemplo por quitar.',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveFailed =>
      'No se pudieron quitar los datos de ejemplo.';

  @override
  String get modulesSetupTitle => 'Configuración';

  @override
  String get modulesSetupBody =>
      'Repasa de nuevo las opciones de la primera vez. No se elimina nada.';

  @override
  String get modulesSetupButton => 'Volver a ejecutar la configuración';

  @override
  String get rpgTitle => 'Progreso';

  @override
  String get rpgTabsLabel => 'Secciones de progreso';

  @override
  String get rpgTabCharacter => 'Personaje';

  @override
  String get rpgTabCards => 'Cartas';

  @override
  String get rpgTabProgram => 'Reinicio de 66 días';

  @override
  String get rpgTabAchievements => 'Logros';

  @override
  String get rpgTabSeasons => 'Temporadas';

  @override
  String get rpgTabRecords => 'Récords';

  @override
  String get rpgOpenFromHabits => 'Progreso';

  @override
  String get rpgLoadErrorTitle => 'No se pudo cargar tu progreso';

  @override
  String get rpgLoadError => 'No se perdió nada. Inténtalo de nuevo.';

  @override
  String get rpgRetry => 'Intentar de nuevo';

  @override
  String get rpgLoading => 'Cargando tu progreso';

  @override
  String rpgLevel(int level) {
    return 'Nivel $level';
  }

  @override
  String rpgXpInLevel(int current, int needed) {
    return '$current de $needed XP para el siguiente nivel';
  }

  @override
  String rpgTotalXp(int xp) {
    return '$xp XP en total';
  }

  @override
  String rpgLevelBarLabel(int level) {
    return 'Progreso del nivel $level';
  }

  @override
  String get rpgBeginningTitle => 'Tu historia empieza aquí';

  @override
  String get rpgBeginningBody =>
      'Eres de nivel 1 y aún no tienes XP. Termina una tarea, marca un hábito o completa una sesión de enfoque y aparecerá aquí.';

  @override
  String get rpgStatsHeading => 'Atributos';

  @override
  String get rpgStatStrength => 'Fuerza';

  @override
  String get rpgStatIntelligence => 'Inteligencia';

  @override
  String get rpgStatDiscipline => 'Disciplina';

  @override
  String get rpgStatWisdom => 'Sabiduría';

  @override
  String get rpgStatFocus => 'Enfoque';

  @override
  String get rpgStatBlurbStrength => 'Salud, ejercicio y hábitos físicos.';

  @override
  String get rpgStatBlurbIntelligence => 'Aprendizaje, lectura y crecimiento.';

  @override
  String get rpgStatBlurbDiscipline =>
      'Tareas terminadas, hábitos mantenidos y trabajo entregado.';

  @override
  String get rpgStatBlurbWisdom => 'Planificación, dinero y reflexión.';

  @override
  String get rpgStatBlurbFocus => 'Trabajo profundo y sesiones de enfoque.';

  @override
  String rpgStatLevelXp(int level, int xp) {
    return 'Nivel $level · $xp XP';
  }

  @override
  String rpgStatToNext(int current, int needed) {
    return '$current de $needed XP para el siguiente nivel';
  }

  @override
  String get rpgStatDetailHow => 'Qué lo hace subir';

  @override
  String get rpgStatRulesFocus =>
      'Cada sesión de enfoque terminada suma XP de enfoque: un punto por cada cinco minutos, mínimo dos.';

  @override
  String get rpgStatRulesDiscipline =>
      'Cada hábito marcado suma 3 y cada registro de los 66 días suma 5. Una tarea completada suma 4 cuando su categoría no es una de las otras.';

  @override
  String get rpgStatRulesOther =>
      'Una tarea completada de la categoría correspondiente suma 4 XP a este atributo.';

  @override
  String get rpgStatClose => 'Cerrar';

  @override
  String get rpgHardHeading => 'Modo difícil';

  @override
  String get rpgHardOffSummary =>
      'Desactivado. Actívalo para perder una vida cada día sin una tarea, hábito o sesión de enfoque completados.';

  @override
  String get rpgHardOnSummary =>
      'Activado. Un día sin una tarea, hábito o sesión de enfoque completados cuesta una vida.';

  @override
  String rpgHardLives(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count vidas',
      one: 'Queda 1 vida',
    );
    return '$_temp0';
  }

  @override
  String rpgHardStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días limpios seguidos',
      one: '1 día limpio seguido',
    );
    return '$_temp0';
  }

  @override
  String get rpgHardSwitch => 'Modo difícil';

  @override
  String get rpgHardOnTitle => '¿Activar el modo difícil?';

  @override
  String rpgHardOnBody(int xp) {
    return 'Desde mañana, cada día sin una tarea, hábito o sesión de enfoque completados cuesta una vida. Cuando se acabe la última de tus 3 vidas pierdes $xp XP y las vidas vuelven a 3.';
  }

  @override
  String get rpgHardOnConfirm => 'Activar';

  @override
  String get rpgHardOffTitle => '¿Desactivar el modo difícil?';

  @override
  String get rpgHardOffBody =>
      'Las vidas y la racha de días limpios dejan de contarse. Los días ya juzgados se quedan juzgados.';

  @override
  String get rpgHardOffConfirm => 'Desactivar';

  @override
  String get rpgHardCancel => 'Cancelar';

  @override
  String get rpgHardFailed =>
      'No se pudo cambiar el modo difícil. No se cambió nada.';

  @override
  String get rpgRecentHeading => 'XP reciente';

  @override
  String get rpgRecentEmpty =>
      'El XP que ganes aparece aquí, de lo más reciente a lo más antiguo.';

  @override
  String get rpgHistoryOpen => 'Historial de XP';

  @override
  String get rpgHistoryEmpty => 'Aún no hay XP.';

  @override
  String rpgAwardRow(String what, int xp, String date) {
    return '$what, $xp XP, $date';
  }

  @override
  String rpgXpGain(int xp) {
    return '+$xp XP';
  }

  @override
  String rpgXpLoss(int xp) {
    return '-$xp XP';
  }

  @override
  String get rpgKindTaskComplete => 'Tarea completada';

  @override
  String get rpgKindHabitComplete => 'Hábito marcado';

  @override
  String get rpgKindRoutineStep => 'Paso de rutina';

  @override
  String get rpgKindStreakDay => 'Día de racha';

  @override
  String get rpgKindStreak7 => 'Racha de 7 días';

  @override
  String get rpgKindStreak30 => 'Racha de 30 días';

  @override
  String get rpgKindStreak100 => 'Racha de 100 días';

  @override
  String get rpgKindSprintComplete => 'Sprint completado';

  @override
  String get rpgKindGoalKrProgress => 'Progreso de resultado clave';

  @override
  String get rpgKindFocusSession => 'Sesión de enfoque';

  @override
  String get rpgKindFocus1h => 'Una hora de enfoque';

  @override
  String get rpgKindDailyLogin => 'Inicio de sesión diario';

  @override
  String get rpgKindWeeklyChallenge => 'Reto semanal';

  @override
  String get rpgKindCombo5 => 'Combo de 5';

  @override
  String get rpgKindCombo10 => 'Combo de 10';

  @override
  String get rpgKindBadgeEarned => 'Insignia obtenida';

  @override
  String get rpgKindCardEarned => 'Carta obtenida';

  @override
  String get rpgKindProgramCheckIn => 'Registro del Reinicio de 66 días';

  @override
  String get rpgKindHardModePenalty => 'Penalización del modo difícil';

  @override
  String get rpgKindOther => 'Premio';

  @override
  String rpgSummaryCards(int owned, int total) {
    return '$owned de $total cartas';
  }

  @override
  String rpgSummaryBadges(int owned, int total) {
    return '$owned de $total insignias';
  }

  @override
  String rpgSummaryShields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count escudos de racha',
      one: '1 escudo de racha',
    );
    return '$_temp0';
  }

  @override
  String rpgSummaryCombo(int count) {
    return 'Combo de hoy: $count';
  }

  @override
  String rpgSeasonHeading(int number) {
    return 'Temporada $number';
  }

  @override
  String rpgSeasonLine(int xp, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'quedan $days días',
      one: 'queda 1 día',
    );
    return '$xp XP, $_temp0';
  }

  @override
  String get rpgSeasonNone => 'Tu primera temporada empieza con tu primer XP.';

  @override
  String get rpgSeeCards => 'Cartas';

  @override
  String get rpgSeeBadges => 'Logros';

  @override
  String get rpgSeeProgram => 'Reinicio de 66 días';

  @override
  String get rpgSeeSeasons => 'Temporadas';

  @override
  String get rpgCelebrationsHeading => 'Celebraciones';

  @override
  String get rpgCelebrationsSwitch => 'Mostrar celebraciones';

  @override
  String get rpgCelebrationsHelp =>
      'Un mensaje corto cuando subes de nivel u obtienes una insignia o una carta. Solo en este dispositivo. El XP se gana de todos modos.';

  @override
  String get rpgCelebrationsFailed => 'No se pudo guardar ese ajuste.';

  @override
  String get rcardHeading => 'Colección';

  @override
  String rcardProgressLine(int owned, int total) {
    return '$owned de $total cartas';
  }

  @override
  String get rcardRarityCommon => 'Común';

  @override
  String get rcardRarityRare => 'Rara';

  @override
  String get rcardRarityEpic => 'Épica';

  @override
  String get rcardRarityLegendary => 'Legendaria';

  @override
  String rcardRarityProgress(String rarity, int owned, int total) {
    return '$rarity: $owned de $total';
  }

  @override
  String get rcardFilterAll => 'Todas';

  @override
  String get rcardStateOwned => 'Obtenida';

  @override
  String get rcardStateLocked => 'Bloqueada';

  @override
  String rcardEarnedOn(String date) {
    return 'Obtenida el $date';
  }

  @override
  String rcardTileLabel(String name, String rarity, String state) {
    return '$name, $rarity, $state';
  }

  @override
  String get rcardHintHeading => 'Cómo conseguirla';

  @override
  String get rcardNoMatchTitle => 'Ninguna carta coincide';

  @override
  String get rcardNoMatchBody =>
      'Prueba con otra rareza o muestra todas las cartas.';

  @override
  String get rcardClearFilters => 'Mostrar todas las cartas';

  @override
  String get rcardClose => 'Cerrar';

  @override
  String get rprogEmptyTitle => 'Crea un hábito en 66 días';

  @override
  String get rprogEmptyBody =>
      'Elige una cosa y regístrala cada día durante 66 días. Un día fallado no lo termina: tú decides cuándo empezar de nuevo.';

  @override
  String get rprogStart => 'Empezar hoy';

  @override
  String get rprogStartFailed => 'No se pudo iniciar el programa.';

  @override
  String rprogDayOf(int day) {
    return 'Día $day de 66';
  }

  @override
  String rprogStatChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días registrados',
      one: '1 día registrado',
    );
    return '$_temp0';
  }

  @override
  String rprogStatMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días fallados',
      one: '1 día fallado',
    );
    return '$_temp0';
  }

  @override
  String rprogStatStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Racha de $count días',
      one: 'Racha de 1 día',
    );
    return '$_temp0';
  }

  @override
  String get rprogCheckIn => 'Registrar hoy';

  @override
  String get rprogCheckedToday => 'Registrado hoy';

  @override
  String rprogCheckInTitle(int day) {
    return 'Registrar el día $day';
  }

  @override
  String get rprogNoteLabel => 'Nota (opcional)';

  @override
  String get rprogNoteHint => '¿Cómo te fue hoy?';

  @override
  String get rprogCheckInSave => 'Registrar';

  @override
  String get rprogCancel => 'Cancelar';

  @override
  String get rprogCheckInFailed => 'No se pudo guardar el registro.';

  @override
  String rprogEnded(int count) {
    return 'Terminaron los 66 días: se registraron $count de 66. Empieza un programa nuevo cuando quieras.';
  }

  @override
  String get rprogCompleted => 'Los 66 días están registrados. ¡Bien hecho!';

  @override
  String get rprogGridLabel => 'Los 66 días';

  @override
  String rprogCellChecked(int day) {
    return 'Día $day, registrado';
  }

  @override
  String rprogCellMissed(int day) {
    return 'Día $day, fallado';
  }

  @override
  String rprogCellToday(int day) {
    return 'Día $day, hoy, aún sin registrar';
  }

  @override
  String rprogCellFuture(int day) {
    return 'Día $day, todavía no';
  }

  @override
  String rprogNoteTitle(int day) {
    return 'Nota del día $day';
  }

  @override
  String get rprogNoteEmpty => 'No hay nota para este día.';

  @override
  String get rprogNoteSave => 'Guardar nota';

  @override
  String get rprogNoteSaveFailed => 'No se pudo guardar la nota.';

  @override
  String rprogResetNudge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días fallados seguidos.',
      one: '1 día fallado seguido.',
    );
    return '$_temp0 Fallar días no termina el programa. Si quieres una racha limpia, puedes empezar de nuevo. Nada se reinicia solo.';
  }

  @override
  String get rprogReset => 'Reiniciar programa';

  @override
  String get rprogResetTitle => '¿Reiniciar el programa de 66 días?';

  @override
  String rprogResetMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días registrados',
      one: '1 día registrado',
    );
    return 'Esto archiva el programa y sus $_temp0. No se puede deshacer. El XP que ganaste se queda.';
  }

  @override
  String get rprogResetPhrase => 'reiniciar';

  @override
  String get rprogResetField => 'Escribe \"reiniciar\" para confirmar';

  @override
  String get rprogResetDisabled => 'Escribe la palabra para continuar';

  @override
  String get rprogResetConfirm => 'Reiniciar';

  @override
  String get rprogResetFailed => 'No se pudo reiniciar el programa.';

  @override
  String get rprogHistoryHeading => 'Programas anteriores';

  @override
  String rprogHistoryLine(String title, String date, int checked) {
    return '$title, iniciado el $date: $checked de 66 días';
  }

  @override
  String get rprogHistoryReset => 'Reiniciado';

  @override
  String get rprogHistoryDone => 'Completado';

  @override
  String get rprogHistoryEnded => 'Terminado';

  @override
  String rbadgeSummary(int owned, int total, int percent) {
    return '$owned de $total obtenidas, $percent% completado';
  }

  @override
  String rbadgeTierCount(String tier, int owned, int total) {
    return '$tier: $owned de $total';
  }

  @override
  String get rbadgeTierBronze => 'Bronce';

  @override
  String get rbadgeTierSilver => 'Plata';

  @override
  String get rbadgeTierGold => 'Oro';

  @override
  String get rbadgeTierDiamond => 'Diamante';

  @override
  String get rbadgeFilterAll => 'Todas';

  @override
  String get rbadgeStateEarned => 'Obtenida';

  @override
  String get rbadgeStateNotYet => 'Aún no';

  @override
  String rbadgeTileLabel(String name, String tier, String state) {
    return '$name, $tier, $state';
  }

  @override
  String rbadgeProgress(int current, int target) {
    return '$current de $target';
  }

  @override
  String rbadgeEarnedOn(String date) {
    return 'Obtenida el $date';
  }

  @override
  String get rbadgeCondition => 'Qué se necesita';

  @override
  String rbadgeNeeds(String description, int target) {
    return '$description Se necesita $target.';
  }

  @override
  String get rbadgeNoMatchTitle => 'Ninguna insignia coincide';

  @override
  String get rbadgeNoMatchBody =>
      'Prueba con otro nivel o muestra todas las insignias.';

  @override
  String get rbadgeClear => 'Mostrar todas las insignias';

  @override
  String get rbadgeClose => 'Cerrar';

  @override
  String get rcelDismiss => 'Descartar';

  @override
  String get rcelView => 'Ver';

  @override
  String get rcelRegion => 'Celebración';

  @override
  String rcelLevelUp(int level) {
    return 'Nivel $level';
  }

  @override
  String rcelLevelUpBody(int level) {
    return 'Llegaste al nivel $level.';
  }

  @override
  String rcelBadge(String name) {
    return 'Insignia obtenida: $name';
  }

  @override
  String get rcelBadgeUnknown => 'Insignia obtenida';

  @override
  String rcelCard(String name) {
    return 'Carta desbloqueada: $name';
  }

  @override
  String get rcelCardUnknown => 'Carta desbloqueada';

  @override
  String get rcelProgram => 'Reinicio de 66 días completado';

  @override
  String get rcelProgramBody => 'Los 66 días están registrados.';

  @override
  String get rcelChallenge => 'Reto semanal completado';

  @override
  String rcelStreak(int count) {
    return 'Racha de $count días';
  }

  @override
  String rcelCombo(int count) {
    return 'Combo de $count';
  }

  @override
  String rcelXp(int amount) {
    return '+$amount XP';
  }

  @override
  String rcelSeasonEnded(int number, String rank) {
    return 'Terminó la temporada $number: $rank';
  }

  @override
  String get rseasonNoneTitle => 'Aún no hay temporada';

  @override
  String get rseasonNoneBody =>
      'Tu primera temporada de 30 días empieza el día en que ganes tu primer XP.';

  @override
  String rseasonRange(String start, String end) {
    return '$start a $end';
  }

  @override
  String rseasonDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String rseasonXp(int xp) {
    return '$xp XP';
  }

  @override
  String rseasonTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas completadas',
      one: '1 tarea completada',
    );
    return '$_temp0';
  }

  @override
  String get rseasonFirst =>
      'Esta es tu primera temporada, así que todavía no hay nada que superar. Cada XP que ganes ahora marca el listón de la siguiente.';

  @override
  String rseasonRival(int xp) {
    return 'Tu mejor temporada anterior: $xp XP';
  }

  @override
  String rseasonGap(int xp) {
    return '$xp XP para superarla';
  }

  @override
  String get rseasonAhead => 'Vas por delante de tu mejor temporada anterior.';

  @override
  String rseasonProjected(int xp, String rank) {
    return 'Vas camino de $xp XP, $rank';
  }

  @override
  String get rseasonHistoryHeading => 'Temporadas anteriores';

  @override
  String rseasonRowLabel(int number, int xp, String rank) {
    return 'Temporada $number, $xp XP, $rank';
  }

  @override
  String get rseasonClose => 'Cerrar';

  @override
  String rseasonRankEarned(String rank) {
    return 'Rango obtenido: $rank';
  }

  @override
  String get rseasonRankHelpOpen => 'Cómo funcionan los rangos';

  @override
  String get rseasonRankHelpTitle => 'Rangos de temporada';

  @override
  String get rseasonRankHelpBody =>
      'El rango de una temporada compara su XP con tu mejor temporada anterior.';

  @override
  String rseasonRankBelow(String rank, int percent) {
    return '$rank: menos del $percent% de ella';
  }

  @override
  String rseasonRankFrom(String rank, int percent) {
    return '$rank: $percent% o más';
  }

  @override
  String get rseasonRankFirstRule =>
      'Una primera temporada no tiene con qué compararse: cualquier XP cuenta como 120% y ningún XP como 0%.';

  @override
  String get rseasonRankBronze => 'Bronce';

  @override
  String get rseasonRankSilver => 'Plata';

  @override
  String get rseasonRankGold => 'Oro';

  @override
  String get rseasonRankPlatinum => 'Platino';

  @override
  String get rseasonRankDiamond => 'Diamante';

  @override
  String get rseasonRankLegend => 'Leyenda';

  @override
  String get rrecHeading => 'Récords personales';

  @override
  String rrecNeeds(int min, int have) {
    return 'Los récords aparecen después de $min días con tareas, sesiones de enfoque o hábitos completados. Llevas $have.';
  }

  @override
  String rrecDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String rrecTasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    return '$_temp0';
  }

  @override
  String get rrecMostTasks => 'Más tareas en un día';

  @override
  String rrecOnDate(String what, String date) {
    return '$what el $date';
  }

  @override
  String get rrecLongestRun => 'Racha más larga de días activos';

  @override
  String get rrecFocusDay => 'Más enfoque en un día';

  @override
  String get rrecFocusWeek => 'Más enfoque en una semana';

  @override
  String rrecMinutesOn(int minutes, String date) {
    return '$minutes min el $date';
  }

  @override
  String rrecMinutesWeek(int minutes, String date) {
    return '$minutes min, semana del $date';
  }

  @override
  String get rrecWeekday => 'Día de la semana más productivo';

  @override
  String get rrecHour => 'Hora más productiva';

  @override
  String rrecWithCount(String label, String tasks) {
    return '$label ($tasks)';
  }

  @override
  String get rrecBestMonth => 'Mejor mes';

  @override
  String get rrecWrappedHeading => 'Tu año en resumen';

  @override
  String get rrecYearPicker => 'Año';

  @override
  String rrecWrappedNeeds(int min, int year, int have) {
    return 'Tu año en resumen necesita al menos $min días activos en $year. Llevas $have.';
  }

  @override
  String get rrecWrappedNoHistory =>
      'Aún no hay nada registrado. Cuando completes tareas, uses el enfoque o marques hábitos, tu año en resumen aparecerá aquí.';

  @override
  String rrecStoryActive(String span, int year) {
    return '$span en $year';
  }

  @override
  String get rrecStoryActiveLead => 'Días activos';

  @override
  String rrecStoryTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas completadas',
      one: '1 tarea completada',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryBestDay(String date, String tasks) {
    return 'Mejor día: $date, $tasks';
  }

  @override
  String rrecStoryFocus(int minutes) {
    return '$minutes minutos de enfoque';
  }

  @override
  String rrecStoryHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hábitos marcados',
      one: '1 hábito marcado',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryXp(int xp) {
    return '$xp XP ganados';
  }

  @override
  String rrecStoryLevels(int from, int to) {
    return 'Del nivel $from al nivel $to';
  }

  @override
  String rrecStoryBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count insignias obtenidas',
      one: '1 insignia obtenida',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartas desbloqueadas',
      one: '1 carta desbloqueada',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryRun(String span) {
    return 'Racha más larga: $span';
  }

  @override
  String rrecStoryMonth(String month) {
    return 'Mes con más actividad: $month';
  }

  @override
  String rrecStoryWeekday(String day) {
    return 'Día de la semana con más actividad: $day';
  }

  @override
  String rrecPageLabel(int page, int total) {
    return 'Página $page de $total';
  }

  @override
  String get rrecNext => 'Siguiente';

  @override
  String get rrecPrevious => 'Anterior';

  @override
  String get rrecShare => 'Guardar como imagen';

  @override
  String get rrecShareTitle => 'Guarda tu año en resumen';

  @override
  String rrecShareName(int year) {
    return 'taskflow-$year.png';
  }

  @override
  String get rrecShareDone => 'Imagen guardada.';

  @override
  String get rrecShareFailed => 'No se pudo guardar la imagen.';

  @override
  String get cfieldSectionTitle => 'Tareas';

  @override
  String get cfieldRowTitle => 'Campos personalizados';

  @override
  String get cfieldRowBody =>
      'Campos extra que pueden tener las tareas: texto, números, calificaciones, relojes, lugares, botones';

  @override
  String get cfieldKeywords =>
      'campos personalizados propiedades columnas atributos reloj mundial ubicación botón calificación';

  @override
  String get cfieldTitle => 'Campos personalizados';

  @override
  String get cfieldBack => 'Volver a Ajustes';

  @override
  String get cfieldIntro =>
      'Los campos aparecen en los detalles de cada tarea. Eliminar un campo quita sus valores de todas las tareas.';

  @override
  String get cfieldEmptyTitle => 'Aún no hay campos personalizados';

  @override
  String get cfieldEmptyBody =>
      'Un campo personalizado agrega un detalle tuyo a las tareas, como el nombre de un cliente, una calificación, la hora en otra ciudad o un botón que hace algo. Crea uno y aparecerá en todas las tareas.';

  @override
  String get cfieldNew => 'Nuevo campo';

  @override
  String get cfieldNewTitle => 'Nuevo campo';

  @override
  String get cfieldEditTitle => 'Editar campo';

  @override
  String get cfieldNameLabel => 'Nombre';

  @override
  String get cfieldTypeLabel => 'Tipo';

  @override
  String get cfieldTypeFixed =>
      'El tipo no se puede cambiar después de crear el campo.';

  @override
  String get cfieldTypeText => 'Texto';

  @override
  String get cfieldTypeNumber => 'Número';

  @override
  String get cfieldTypeUrl => 'Enlace';

  @override
  String get cfieldTypeCheckbox => 'Casilla';

  @override
  String get cfieldTypeSelect => 'Opción';

  @override
  String get cfieldTypeRating => 'Calificación';

  @override
  String get cfieldTypeDate => 'Fecha';

  @override
  String get cfieldTypeWorldClock => 'Reloj mundial';

  @override
  String get cfieldTypeLocation => 'Ubicación';

  @override
  String get cfieldTypeButton => 'Botón';

  @override
  String get cfieldTypeUnknown => 'Tipo desconocido';

  @override
  String cfieldUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usado en $count tareas',
      one: 'Usado en 1 tarea',
      zero: 'Sin usar',
    );
    return '$_temp0';
  }

  @override
  String cfieldEditField(String name) {
    return 'Editar $name';
  }

  @override
  String cfieldMoveUp(String name) {
    return 'Subir $name';
  }

  @override
  String cfieldMoveDown(String name) {
    return 'Bajar $name';
  }

  @override
  String cfieldDeleteField(String name) {
    return 'Eliminar $name';
  }

  @override
  String cfieldDeleteTitle(String name) {
    return '¿Eliminar \"$name\"?';
  }

  @override
  String get cfieldDeleteMessage =>
      'El campo desaparece de todas las tareas. Puedes deshacerlo justo después.';

  @override
  String get cfieldDeleteValues => 'Valores que se pierden';

  @override
  String get cfieldDeleteConfirm => 'Eliminar campo';

  @override
  String get cfieldCancel => 'Cancelar';

  @override
  String get cfieldSave => 'Guardar';

  @override
  String get cfieldSaving => 'Guardando el campo';

  @override
  String get cfieldSaveFailed =>
      'No se pudo guardar el campo. No se cambió nada.';

  @override
  String cfieldDeleted(String name) {
    return '\"$name\" eliminado';
  }

  @override
  String get cfieldErrorNameRequired => 'Ponle un nombre al campo.';

  @override
  String cfieldErrorNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String cfieldErrorNameTaken(String name) {
    return 'Ya existe un campo llamado \"$name\".';
  }

  @override
  String get cfieldOptionsLabel => 'Opciones';

  @override
  String get cfieldOptionHint => 'Agrega una opción';

  @override
  String get cfieldOptionAdd => 'Agregar opción';

  @override
  String cfieldRemoveOption(String option) {
    return 'Quitar $option';
  }

  @override
  String get cfieldErrorOptionTaken => 'Esa opción ya está en la lista.';

  @override
  String get cfieldErrorOptionsRequired => 'Agrega al menos una opción.';

  @override
  String get cfieldButtonLabel => 'Texto del botón';

  @override
  String get cfieldButtonAction => 'Al pulsarlo';

  @override
  String get cfieldErrorButtonLabel => 'Ponle un texto al botón.';

  @override
  String get cfieldActionComplete => 'Completar la tarea';

  @override
  String get cfieldActionNotify => 'Mostrar un mensaje de recordatorio';

  @override
  String get cfieldActionLog => 'Contar la pulsación';

  @override
  String get cfieldActionDuplicate => 'Duplicar la tarea';

  @override
  String get cfieldShowOnCards => 'Mostrar en las tarjetas de la galería';

  @override
  String get cfieldPanelTitle => 'Campos personalizados';

  @override
  String get cfieldPanelEmpty =>
      'Esta tarea aún no tiene campos personalizados.';

  @override
  String get cfieldPanelManage => 'Gestionar campos personalizados';

  @override
  String get cfieldValueFailed =>
      'No se pudo guardar ese valor. Se restauró lo anterior.';

  @override
  String cfieldValueUnreadable(String type) {
    return 'El valor guardado no encaja en un campo de tipo $type, así que se muestra vacío.';
  }

  @override
  String get cfieldOptionsNone => 'Sin opciones';

  @override
  String get cfieldSelectHint => 'Elige una';

  @override
  String get cfieldErrorNumber => 'Escribe un número.';

  @override
  String get cfieldErrorUrl => 'Escribe una dirección web como example.com.';

  @override
  String get cfieldErrorDate => 'Escribe una fecha real.';

  @override
  String get cfieldErrorOption => 'Elige una de las opciones.';

  @override
  String get cfieldErrorRange => 'Usa una calificación del 1 al 5.';

  @override
  String get cfieldErrorShape => 'Ese valor no es válido para este campo.';

  @override
  String cfieldRatingStar(int stars, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars estrellas',
      one: '$stars estrella',
    );
    return '$_temp0 para $name';
  }

  @override
  String get cfieldLocationHint => 'Dirección o nombre del lugar';

  @override
  String get cfieldLatitude => 'Latitud';

  @override
  String get cfieldLongitude => 'Longitud';

  @override
  String get cfieldErrorLocation =>
      'Escribe una dirección, y ambas coordenadas o ninguna.';

  @override
  String get cfieldOpenInMaps => 'Abrir en mapas';

  @override
  String get cfieldOpenInMapsNone => 'Primero escribe una ubicación.';

  @override
  String get cfieldMapFailed => 'Ninguna app pudo abrir ese lugar.';

  @override
  String cfieldButtonClicks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pulsado $count veces',
      one: 'Pulsado una vez',
      zero: 'Aún sin pulsar',
    );
    return '$_temp0';
  }

  @override
  String cfieldButtonBroken(String name) {
    return 'El botón \"$name\" no está configurado. Edita el campo para arreglarlo.';
  }

  @override
  String get cfieldButtonDoneComplete => 'Tarea completada.';

  @override
  String get cfieldButtonDoneDuplicate => 'Tarea duplicada.';

  @override
  String cfieldButtonDoneNotify(String label) {
    return '$label pulsado. No olvides este.';
  }

  @override
  String get cfieldButtonDoneLog => 'Pulsación contada.';

  @override
  String get cfieldClockPick => 'Elige una ciudad';

  @override
  String get cfieldClockClear => 'Quitar el reloj';

  @override
  String cfieldClockUnknown(String zone) {
    return 'La zona horaria $zone no se conoce en este dispositivo.';
  }

  @override
  String cfieldClockNow(String city, String time, String day, String delta) {
    return '$city: $time, $day. $delta';
  }

  @override
  String get cfieldClockSame => 'Misma hora que aquí';

  @override
  String cfieldClockAhead(String amount) {
    return '$amount adelante de aquí';
  }

  @override
  String cfieldClockBehind(String amount) {
    return '$amount atrás de aquí';
  }

  @override
  String cfieldClockHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '$hours hora',
    );
    return '$_temp0';
  }

  @override
  String cfieldClockMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String cfieldClockHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get peopleRowTitle => 'Personas';

  @override
  String get peopleRowBody => 'Las personas a quienes se pueden asignar tareas';

  @override
  String get peopleKeywords =>
      'personas asignados asignar responsable equipo miembros avatar';

  @override
  String get peopleTitle => 'Personas';

  @override
  String get peopleBack => 'Volver a Ajustes';

  @override
  String get peopleIntro =>
      'Las tareas se pueden asignar a una persona de esta lista. Eliminar a una persona conserva sus tareas y las deja sin asignar.';

  @override
  String get peopleEmptyTitle => 'Aún no hay personas';

  @override
  String get peopleEmptyBody =>
      'Agrega a las personas a quienes delegas trabajo y luego asígnales una tarea desde sus detalles. Puedes filtrar la lista de tareas por persona.';

  @override
  String get peopleAdd => 'Agregar una persona';

  @override
  String get peopleAddTitle => 'Agregar una persona';

  @override
  String get peopleEditTitle => 'Editar persona';

  @override
  String get peopleNameLabel => 'Nombre';

  @override
  String get peopleAvatarLabel => 'Avatar';

  @override
  String get peopleAvatarHelp =>
      'Un emoji o unas pocas letras. Déjalo vacío para usar su inicial.';

  @override
  String get peopleOptional => 'Opcional';

  @override
  String get peopleSave => 'Guardar';

  @override
  String get peopleCancel => 'Cancelar';

  @override
  String get peopleSaving => 'Guardando';

  @override
  String get peopleSaveFailed => 'No se pudo guardar. No se cambió nada.';

  @override
  String peopleTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
      zero: 'Sin tareas',
    );
    return '$_temp0';
  }

  @override
  String peopleEdit(String name) {
    return 'Editar a $name';
  }

  @override
  String peopleDelete(String name) {
    return 'Eliminar a $name';
  }

  @override
  String peopleDeleteTitle(String name) {
    return '¿Eliminar a $name?';
  }

  @override
  String get peopleDeleteMessage =>
      'Sus tareas se quedan y pasan a estar sin asignar. Puedes deshacerlo justo después.';

  @override
  String get peopleDeleteUnassigned => 'Tareas que quedan sin asignar';

  @override
  String get peopleDeleteConfirm => 'Eliminar persona';

  @override
  String peopleDeleted(String name) {
    return '$name eliminado';
  }

  @override
  String get peopleErrorNameRequired => 'Ponle un nombre a la persona.';

  @override
  String peopleErrorNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String peopleErrorNameTaken(String name) {
    return '$name ya está en la lista.';
  }

  @override
  String get peoplePanelTitle => 'Personas y esfuerzo';

  @override
  String get peopleAssigneeLabel => 'Asignada a';

  @override
  String get peopleUnassignedOption => 'Nadie';

  @override
  String get peopleNone => 'No hay nada que elegir';

  @override
  String get peopleNewHint => 'Agregar una persona y asignar';

  @override
  String get peopleNewAdd => 'Agregar';

  @override
  String get peopleManage => 'Gestionar personas';

  @override
  String get peopleAssigned => 'Tarea asignada.';

  @override
  String get peopleUnassigned => 'Tarea sin asignar.';

  @override
  String get peopleAssignFailed =>
      'No se pudo guardar. Se restauró lo anterior.';

  @override
  String get peoplePointsLabel => 'Puntos de historia';

  @override
  String get peoplePointsNone => 'Sin estimar';

  @override
  String peoplePointsSet(int points) {
    return 'Puntos de historia definidos en $points.';
  }

  @override
  String get peoplePointsCleared => 'Puntos de historia borrados.';

  @override
  String get peoplePointsFailed =>
      'No se pudieron guardar los puntos de historia. Se restauró lo anterior.';

  @override
  String peopleVotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votos',
      one: '1 voto',
      zero: 'Sin votos',
    );
    return '$_temp0';
  }

  @override
  String get peopleVoteAdd => 'Votar por esta tarea';

  @override
  String get peopleVoteRemove => 'Retirar mi voto';

  @override
  String get peopleVoteAdded => 'Voto agregado.';

  @override
  String get peopleVoteRemoved => 'Voto retirado.';

  @override
  String get peopleVoteFailed =>
      'No se pudo guardar el voto. Se restauró lo anterior.';

  @override
  String get peopleSortByVotes => 'Más votadas primero';

  @override
  String get galleryViewName => 'Galería';

  @override
  String get galleryFieldYes => 'Sí';

  @override
  String galleryFieldRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estrellas',
      one: '$count estrella',
    );
    return '$_temp0';
  }

  @override
  String galleryFieldLine(String name, String value) {
    return '$name: $value';
  }

  @override
  String get tfilesViewName => 'Archivos';

  @override
  String get tfilesKindImage => 'Imágenes';

  @override
  String get tfilesKindDocument => 'Documentos';

  @override
  String get tfilesKindAudio => 'Audio';

  @override
  String get tfilesKindVideo => 'Video';

  @override
  String get tfilesKindOther => 'Otros';

  @override
  String get tfilesEmptyTitle =>
      'Los archivos en tareas aún no están disponibles';

  @override
  String get tfilesEmptyBody =>
      'Esta vista listará los archivos adjuntos a tus tareas. Adjuntar un archivo a una tarea aún no está hecho, así que no hay nada que mostrar. Tus tareas y sus datos no se ven afectados.';

  @override
  String get tfilesNoResultsTitle => 'No hay archivos de este tipo';

  @override
  String tfilesNoResults(String kind) {
    return 'No hay $kind adjuntos a ninguna tarea.';
  }

  @override
  String get tfilesClearFilter => 'Mostrar todos los archivos';

  @override
  String tfilesFilterAll(int count) {
    return 'Todos ($count)';
  }

  @override
  String tfilesFilterKind(String kind, int count) {
    return '$kind ($count)';
  }

  @override
  String get tfilesPickOne => 'Elige un archivo para ver sus detalles.';

  @override
  String tfilesRowLabel(String name, String task, String size) {
    return '$name, en $task, $size';
  }

  @override
  String get tfilesPendingBadge => 'Aún no está aquí';

  @override
  String get tfilesPendingBody =>
      'Este archivo todavía no llegó a este dispositivo. Aparece aquí cuando se haya sincronizado.';

  @override
  String get tfilesOpenTask => 'Abrir la tarea';

  @override
  String get eisenLink => 'Matriz de Eisenhower';

  @override
  String get eisenPaletteCommand => 'Ir a la matriz de Eisenhower';

  @override
  String get eisenTitle => 'Matriz de Eisenhower';

  @override
  String get eisenIntro =>
      'Tareas abiertas ordenadas por urgencia e importancia. La prioridad decide la importancia y la fecha de vencimiento decide la urgencia, así que mover una tarea cambia una o ambas.';

  @override
  String get eisenDoNow => 'Hacer ahora';

  @override
  String get eisenDoNowHint => 'Urgente e importante';

  @override
  String get eisenSchedule => 'Programar';

  @override
  String get eisenScheduleHint => 'Importante, no urgente';

  @override
  String get eisenDelegate => 'Delegar';

  @override
  String get eisenDelegateHint => 'Urgente, no importante';

  @override
  String get eisenEliminate => 'Eliminar';

  @override
  String get eisenEliminateHint => 'Ni urgente ni importante';

  @override
  String get eisenProjectLabel => 'Proyecto';

  @override
  String get eisenAllProjects => 'Todos los proyectos';

  @override
  String get eisenNoProjects => 'No hay nada que elegir';

  @override
  String get eisenRules => 'Reglas de cuadrantes';

  @override
  String get eisenEmptyTitle => 'No hay tareas abiertas que ordenar';

  @override
  String get eisenEmptyBody =>
      'La matriz ordena las tareas que aún tienes por hacer. Agrega una tarea con prioridad y fecha de vencimiento y caerá en un cuadrante.';

  @override
  String get eisenEmptyAction => 'Ir a Tareas';

  @override
  String get eisenQuadrantEmpty => 'No hay nada aquí.';

  @override
  String eisenCountLabel(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
      zero: 'sin tareas',
    );
    return '$name, $_temp0';
  }

  @override
  String eisenTaskMenu(String title) {
    return 'Acciones de $title';
  }

  @override
  String get eisenTaskMenuLabel => 'Acciones de la tarea';

  @override
  String get eisenMoveTo => 'Mover a';

  @override
  String eisenMovedTo(String title, String quadrant) {
    return '\"$title\" se movió a $quadrant.';
  }

  @override
  String get eisenMoveFailed =>
      'No se pudo guardar ese movimiento. La tarea volvió a su lugar.';

  @override
  String get eisenMoveStale =>
      'Esa tarea cambió en otro lugar, así que no se movió. Vuelve a mirarla.';

  @override
  String get eisenRulesTitle => 'Reglas de cuadrantes';

  @override
  String get eisenRulesBody =>
      'Elige qué cuenta como importante y como urgente. Las tareas se reordenan al instante.';

  @override
  String get eisenImportantLabel => 'Importante desde';

  @override
  String eisenImportantOption(String priority) {
    return '$priority y superiores';
  }

  @override
  String get eisenUrgentLabel => 'Urgente cuando vence en';

  @override
  String eisenUrgentOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
      zero: 'Hoy o atrasada',
    );
    return '$_temp0';
  }

  @override
  String get eisenSave => 'Guardar';

  @override
  String get eisenCancel => 'Cancelar';

  @override
  String get eisenSaving => 'Guardando';

  @override
  String get eisenRulesFailed =>
      'No se pudieron guardar las reglas. No se cambió nada.';

  @override
  String get sprintLink => 'Sprints';

  @override
  String get sprintPaletteCommand => 'Ir a Sprints';

  @override
  String get sprintTitle => 'Sprints';

  @override
  String get sprintNew => 'Nuevo sprint';

  @override
  String get sprintNewTitle => 'Nuevo sprint';

  @override
  String get sprintEditTitle => 'Editar sprint';

  @override
  String get sprintEmptyTitle => 'Aún no hay sprints';

  @override
  String get sprintEmptyBody =>
      'Un sprint es un tramo de tiempo corto y fijo, normalmente de una o dos semanas, con un conjunto elegido de tareas para terminar en él. Planea uno, inícialo y mira el burndown para ver si vas al ritmo. Cuando termine, decide qué pasa con lo que quedó sin terminar.';

  @override
  String get sprintPickOne =>
      'Elige un sprint para ver sus tareas y sus números.';

  @override
  String get sprintBackToList => 'Todos los sprints';

  @override
  String get sprintPhasesLabel => 'Fase del sprint';

  @override
  String get sprintPhasePlanned => 'En planificación';

  @override
  String get sprintPhaseActive => 'Activo';

  @override
  String get sprintPhaseCompleted => 'Completado';

  @override
  String sprintTabLabel(String phase, int count) {
    return '$phase ($count)';
  }

  @override
  String get sprintTabEmptyPlanned =>
      'No hay ningún sprint en planificación. Crea uno para empezar a elegir tareas.';

  @override
  String get sprintTabEmptyActive =>
      'No hay ningún sprint en curso. Inicia uno planificado.';

  @override
  String get sprintTabEmptyCompleted => 'Aún no ha terminado ningún sprint.';

  @override
  String sprintDates(String start, String end) {
    return '$start a $end';
  }

  @override
  String sprintTileNumbers(int done, int tasks, int donePoints, int points) {
    return '$done de $tasks tareas, $donePoints de $points puntos';
  }

  @override
  String sprintStats(int done, int tasks, int donePoints, int points) {
    return '$done de $tasks tareas hechas, $donePoints de $points puntos de historia hechos.';
  }

  @override
  String sprintDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Quedan $days días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String sprintOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Terminó hace $days días',
      one: 'Terminó hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String get sprintStart => 'Iniciar sprint';

  @override
  String get sprintComplete => 'Completar sprint';

  @override
  String get sprintEdit => 'Editar';

  @override
  String get sprintDelete => 'Eliminar';

  @override
  String get sprintCancel => 'Cancelar';

  @override
  String get sprintSave => 'Guardar';

  @override
  String get sprintSaving => 'Guardando el sprint';

  @override
  String get sprintSaveFailed =>
      'No se pudo guardar el sprint. No se cambió nada.';

  @override
  String get sprintWriteFailed =>
      'No se pudo guardar ese cambio. Se restauró lo anterior.';

  @override
  String sprintStartBlocked(String name) {
    return 'Solo puede haber un sprint activo. Primero completa \"$name\".';
  }

  @override
  String get sprintStartNotPlanned =>
      'Solo se puede iniciar un sprint que está en planificación.';

  @override
  String sprintStarted(String name) {
    return '\"$name\" iniciado.';
  }

  @override
  String get sprintNameLabel => 'Nombre';

  @override
  String get sprintGoalLabel => 'Objetivo';

  @override
  String get sprintOptional => 'Opcional';

  @override
  String get sprintStartLabel => 'Empieza';

  @override
  String get sprintEndLabel => 'Termina';

  @override
  String get sprintErrorNameRequired => 'Ponle un nombre al sprint.';

  @override
  String sprintErrorNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String get sprintErrorDatesRequired =>
      'Elige una fecha de inicio y una de fin.';

  @override
  String get sprintErrorEndBeforeStart =>
      'Un sprint no puede terminar antes de empezar.';

  @override
  String sprintCompleteTitle(String name) {
    return '¿Completar \"$name\"?';
  }

  @override
  String get sprintCompleteAllDone =>
      'Todas las tareas de este sprint están terminadas.';

  @override
  String sprintCompleteUnfinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas no están terminadas. ¿Qué debe pasar con ellas?',
      one: '1 tarea no está terminada. ¿Qué debe pasar con ella?',
    );
    return '$_temp0';
  }

  @override
  String get sprintCarryLabel => 'Tareas sin terminar';

  @override
  String get sprintCarryNext => 'Moverlas a un sprint planificado';

  @override
  String get sprintCarryNoNext =>
      'No hay ningún sprint planificado al que moverlas.';

  @override
  String get sprintCarryTarget => 'Mover a';

  @override
  String get sprintNoneToPick => 'Ningún sprint planificado';

  @override
  String get sprintCarryBacklog => 'Sacarlas del sprint (de vuelta al backlog)';

  @override
  String get sprintCarryLeave => 'Dejarlas en este sprint, sin terminar';

  @override
  String get sprintCompleteConfirm => 'Completar sprint';

  @override
  String get sprintCompleteFailed =>
      'No se pudo completar el sprint. No se cambió nada.';

  @override
  String sprintCompleted(String name) {
    return '\"$name\" completado.';
  }

  @override
  String sprintDeleteTitle(String name) {
    return '¿Eliminar \"$name\"?';
  }

  @override
  String get sprintDeleteMessage =>
      'Las tareas se quedan; solo se van el sprint y su lista. Puedes deshacerlo justo después.';

  @override
  String get sprintDeleteMemberships => 'Tareas sacadas del sprint';

  @override
  String get sprintDeleteConfirm => 'Eliminar sprint';

  @override
  String sprintDeleted(String name) {
    return '\"$name\" eliminado.';
  }

  @override
  String get sprintBurndownTitle => 'Burndown';

  @override
  String get sprintVelocityTitle => 'Velocidad';

  @override
  String get sprintTasksTitle => 'Tareas';

  @override
  String get sprintAddTasks => 'Agregar tareas';

  @override
  String get sprintTasksEmpty =>
      'Aún no hay tareas. Agrega algunas de tus tareas abiertas.';

  @override
  String sprintTasksAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se agregaron $count tareas.',
      one: 'Se agregó 1 tarea.',
    );
    return '$_temp0';
  }

  @override
  String sprintTaskRemoved(String title) {
    return 'Se quitó \"$title\" del sprint.';
  }

  @override
  String sprintRemoveTask(String title) {
    return 'Quitar $title del sprint';
  }

  @override
  String sprintPointsFor(String title) {
    return 'Puntos de historia de $title';
  }

  @override
  String sprintPointsOption(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points puntos',
      one: '$points punto',
    );
    return '$_temp0';
  }

  @override
  String get sprintVelocityEmpty =>
      'Completa un sprint para ver cuánto entregas en uno.';

  @override
  String sprintVelocityRow(String name, int done, int committed) {
    return '$name: $done de $committed puntos';
  }

  @override
  String sprintVelocityAverage(String points) {
    return 'Promedio de los últimos tres sprints: $points puntos.';
  }

  @override
  String get sprintPickTitle => 'Agregar tareas';

  @override
  String get sprintPickBody => 'Tareas abiertas que no están en otro sprint.';

  @override
  String get sprintPickSearch => 'Buscar tareas';

  @override
  String get sprintPickClear => 'Borrar búsqueda';

  @override
  String get sprintPickEmpty =>
      'Todas las tareas abiertas ya están en un sprint.';

  @override
  String get sprintPickNoMatch => 'Ninguna tarea coincide.';

  @override
  String sprintPickRow(String title, int points) {
    return '$title ($points puntos)';
  }

  @override
  String sprintPickAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Agregar $count tareas',
      one: 'Agregar 1 tarea',
      zero: 'Agregar',
    );
    return '$_temp0';
  }

  @override
  String get sprintUnitPoints => 'puntos';

  @override
  String get sprintUnitTasks => 'tareas';

  @override
  String get sprintLegendActual => 'Restante';

  @override
  String get sprintLegendIdeal => 'Ritmo ideal';

  @override
  String get sprintChartNone => 'No hay días que graficar.';

  @override
  String sprintChartNotStarted(int total, String unit) {
    return 'El sprint no ha empezado. $total $unit por hacer.';
  }

  @override
  String sprintChartSummary(int remaining, int total, String unit, int ideal) {
    return 'Quedan $remaining de $total $unit; un ritmo constante dejaría $ideal.';
  }

  @override
  String get ganttViewName => 'Cronograma';

  @override
  String get ganttTitle => 'Hoja de ruta';

  @override
  String get ganttProjectsLink => 'Proyectos';

  @override
  String get ganttScaleLabel => 'Escala';

  @override
  String ganttScaleButton(String scale) {
    return 'Escala: $scale';
  }

  @override
  String get ganttScaleDay => 'Día';

  @override
  String get ganttScaleWeek => 'Semana';

  @override
  String get ganttScaleMonth => 'Mes';

  @override
  String get ganttScaleQuarter => 'Trimestre';

  @override
  String ganttQuarter(int quarter) {
    return 'T $quarter';
  }

  @override
  String get ganttGroupBy => 'Agrupar por';

  @override
  String ganttGroupButton(String group) {
    return 'Grupo: $group';
  }

  @override
  String get ganttGroupNone => 'Sin agrupar';

  @override
  String get ganttGroupProject => 'Proyecto';

  @override
  String get ganttGroupArea => 'Área';

  @override
  String get ganttNoProject => 'Sin proyecto';

  @override
  String get ganttNoArea => 'Sin área';

  @override
  String get ganttCriticalPath => 'Mostrar ruta crítica';

  @override
  String get ganttLegend =>
      'El color de la barra muestra el estado. La parte rellena muestra el progreso. La línea vertical es hoy.';

  @override
  String get ganttArrowsFailed =>
      'No se pudieron cargar las flechas de dependencias. Las barras siguen mostrándose.';

  @override
  String ganttCycleNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas forman parte de dependencias circulares.',
      one: '1 tarea forma parte de una dependencia circular.',
    );
    return '$_temp0';
  }

  @override
  String get ganttEmptyTitle => 'No hay tareas con fecha que graficar';

  @override
  String get ganttEmptyMessage =>
      'Dale a una tarea una fecha de inicio o de vencimiento y aparecerá aquí como una barra.';

  @override
  String ganttSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count barras',
      one: '1 barra',
    );
    return '$_temp0';
  }

  @override
  String ganttBarLabel(String title, String start, String end) {
    return '$title, $start a $end';
  }

  @override
  String get ganttBarCritical => 'En la ruta crítica';

  @override
  String ganttGroupLabel(int count, String label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    return '$label, $_temp0';
  }

  @override
  String get ganttActionEarlier => 'Mover un día antes';

  @override
  String get ganttActionLater => 'Mover un día después';

  @override
  String get ganttActionLonger => 'Terminar un día después';

  @override
  String get ganttActionShorter => 'Terminar un día antes';

  @override
  String get ganttReschedule => 'Reprogramar';

  @override
  String ganttRescheduleTitle(String title) {
    return 'Reprogramar $title';
  }

  @override
  String get ganttFieldStart => 'Inicio';

  @override
  String get ganttFieldDue => 'Vencimiento';

  @override
  String get ganttFieldDate => 'Fecha';

  @override
  String get ganttRangeError =>
      'La fecha de vencimiento no puede ser anterior a la de inicio.';

  @override
  String get ganttSave => 'Guardar fechas';

  @override
  String get ganttOpenTask => 'Abrir tarea';

  @override
  String get ganttOpenDependencies => 'Grafo de dependencias';

  @override
  String ganttMoved(String title) {
    return '$title reprogramada';
  }

  @override
  String ganttMovedConflict(String title, String blocker) {
    return '$title reprogramada. Ahora se superpone con $blocker, de la que depende.';
  }

  @override
  String ganttChangedElsewhere(String title) {
    return '$title se cambió en otro lugar. No se movió nada.';
  }

  @override
  String get cvsZoomIn => 'Acercar';

  @override
  String get cvsZoomOut => 'Alejar';

  @override
  String get cvsFit => 'Ajustar todo a la pantalla';

  @override
  String get cvsPrevious => 'Elemento anterior';

  @override
  String get cvsNext => 'Elemento siguiente';

  @override
  String cvsZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String get cvsMinimap => 'Mapa de vista general. Toca para mover la vista.';

  @override
  String get cvsMoveLeft => 'Mover a la izquierda';

  @override
  String get cvsMoveRight => 'Mover a la derecha';

  @override
  String get cvsMoveUp => 'Mover arriba';

  @override
  String get cvsMoveDown => 'Mover abajo';

  @override
  String get cvsGrow => 'Agrandar';

  @override
  String get cvsShrink => 'Reducir';

  @override
  String get cvsOpen => 'Abrir';

  @override
  String get cvsDelete => 'Eliminar';

  @override
  String get cvsLoading => 'Cargando';

  @override
  String get cvsRetry => 'Intentar de nuevo';

  @override
  String get mmapViewName => 'Mapa mental';

  @override
  String get mmapCanvasLabel => 'Mapa mental de tus tareas';

  @override
  String get mmapRoot => 'Todas las tareas';

  @override
  String get mmapNoProject => 'Sin proyecto';

  @override
  String get mmapEmptyTitle => 'No hay nada que mapear';

  @override
  String get mmapEmptyMessage =>
      'Las tareas que agregues aparecen aquí como ramas.';

  @override
  String get mmapErrorTitle => 'No se cargó el mapa mental';

  @override
  String mmapSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes nodos',
      one: '1 nodo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links vínculos',
      one: '1 vínculo',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String mmapNodeRoot(String title) {
    return '$title, todas las tareas';
  }

  @override
  String mmapNodeProject(String title) {
    return 'Proyecto $title';
  }

  @override
  String mmapNodeTask(String title) {
    return 'Tarea $title';
  }

  @override
  String mmapNodeItem(String title) {
    return 'Elemento de lista $title';
  }

  @override
  String mmapNodeItemDone(String title) {
    return 'Elemento de lista $title, hecho';
  }

  @override
  String mmapNodeExpanded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hijos visibles',
      one: '1 hijo visible',
    );
    return '$_temp0';
  }

  @override
  String mmapNodeCollapsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hijos ocultos',
      one: '1 hijo oculto',
    );
    return '$_temp0';
  }

  @override
  String get mmapExpand => 'Expandir';

  @override
  String get mmapCollapse => 'Contraer';

  @override
  String get mmapAddChild => 'Agregar hijo';

  @override
  String get mmapAddChildTitle => 'Agrega una tarea aquí';

  @override
  String get mmapAddChildHint => 'Nombre de la tarea';

  @override
  String get mmapCancel => 'Cancelar';

  @override
  String get mmapClear => 'Borrar búsqueda';

  @override
  String get mmapMoveTo => 'Mover a…';

  @override
  String mmapMoveTitle(String title) {
    return 'Mover $title bajo';
  }

  @override
  String get mmapMoveSearch => 'Buscar tareas';

  @override
  String get mmapMoveNone => 'Sin padre (nivel superior)';

  @override
  String get mmapMoveNoMatch => 'Ninguna tarea coincide.';

  @override
  String get mmapPickNodeFirst => 'Primero selecciona un nodo.';

  @override
  String get mmapPickTaskFirst => 'Primero selecciona una tarea.';

  @override
  String mmapMoved(String title) {
    return '$title movida';
  }

  @override
  String mmapCycleRefused(String title) {
    return '$title no puede ir ahí: quedaría debajo de sí misma.';
  }

  @override
  String get mmapRelationsFailed =>
      'No se pudieron cargar los vínculos de padre. Las tareas se muestran sin ellos.';

  @override
  String get mmapSaveImage => 'Guardar como imagen';

  @override
  String get mmapSaveImageTitle => 'Guardar el mapa mental como imagen';

  @override
  String get mmapImageName => 'mapa-mental.png';

  @override
  String get mmapImageSaved => 'Imagen guardada.';

  @override
  String get mmapImageFailed => 'No se pudo guardar la imagen.';

  @override
  String get depgTitle => 'Dependencias';

  @override
  String get depgProjectsLink => 'Proyectos';

  @override
  String depgProjectButton(String name) {
    return 'Proyecto: $name';
  }

  @override
  String get depgProjectMenu => 'Elige un proyecto';

  @override
  String get depgNoProject => 'Sin proyecto';

  @override
  String get depgNoTasksTitle => 'No hay tareas aquí';

  @override
  String get depgNoTasksMessage =>
      'Agrega tareas a este proyecto y luego indica cuáles esperan a otras.';

  @override
  String get depgEmptyTitle => 'No hay dependencias definidas';

  @override
  String get depgEmptyMessage =>
      'Una dependencia indica que una tarea no puede empezar antes de que otra termine. Agrega una para ver el orden y la ruta crítica.';

  @override
  String get depgAdd => 'Agregar dependencia';

  @override
  String get depgLinksFailed =>
      'No se pudieron cargar los vínculos de dependencia.';

  @override
  String get depgCycleTitle => 'Dependencia circular';

  @override
  String depgCycleMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ciclos de tareas se esperan entre sí, así que no es posible ningún orden:',
      one:
          '1 ciclo de tareas se esperan entre sí, así que no es posible ningún orden:',
    );
    return '$_temp0';
  }

  @override
  String get depgCritical => 'Mostrar ruta crítica';

  @override
  String depgCriticalSummary(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'Cadena más larga: $_temp0, $_temp1.';
  }

  @override
  String get depgCanvasLabel => 'Grafo de dependencias';

  @override
  String get depgErrorTitle => 'No se cargó el grafo';

  @override
  String depgSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes tareas',
      one: '1 tarea',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links dependencias',
      one: '1 dependencia',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String depgNodeLabel(String title, String status) {
    return '$title, $status';
  }

  @override
  String depgNodeBlockedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'espera $count tareas',
      one: 'espera 1 tarea',
    );
    return '$_temp0';
  }

  @override
  String depgNodeBlocks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bloquea $count tareas',
      one: 'bloquea 1 tarea',
    );
    return '$_temp0';
  }

  @override
  String get depgNodeCyclic => 'parte de una dependencia circular';

  @override
  String get depgNodeCritical => 'en la ruta crítica';

  @override
  String get depgStatusCompleted => 'Completada';

  @override
  String get depgStatusInProgress => 'En curso';

  @override
  String get depgStatusPending => 'Pendiente';

  @override
  String get depgStatusNotStarted => 'Sin empezar';

  @override
  String get depgStatusOnHold => 'En pausa';

  @override
  String get depgStatusCancelled => 'Cancelada';

  @override
  String get depgBlockedByHeading => 'Espera a';

  @override
  String get depgBlocksHeading => 'Bloquea a';

  @override
  String get depgNone => 'Ninguna';

  @override
  String depgRemoveLabel(String title) {
    return 'Quitar dependencia de $title';
  }

  @override
  String get depgOpenTask => 'Abrir tarea';

  @override
  String get depgPickBlocked => '¿Qué tarea tiene que esperar?';

  @override
  String depgPickBlocker(String title) {
    return '¿A qué espera $title?';
  }

  @override
  String get depgSearch => 'Buscar tareas';

  @override
  String get depgClearSearch => 'Borrar búsqueda';

  @override
  String get depgNoMatch => 'Ninguna tarea coincide.';

  @override
  String depgAdded(String blocked, String blocker) {
    return '$blocked ahora espera a $blocker.';
  }

  @override
  String depgRemoved(String blocked, String blocker) {
    return '$blocked ya no espera a $blocker.';
  }

  @override
  String depgCycleRefused(String blocked, String blocker) {
    return '$blocked no puede esperar a $blocker: $blocker ya la espera a ella, directamente o a través de otras tareas.';
  }

  @override
  String get depgSameTask => 'Una tarea no puede esperarse a sí misma.';

  @override
  String get depgRefused => 'No se pudo agregar esa dependencia.';

  @override
  String get wbTitle => 'Pizarra';

  @override
  String get wbUntitled => 'Pizarra sin título';

  @override
  String get wbBoardsLink => 'Todas las pizarras';

  @override
  String get wbNewBoard => 'Nueva pizarra';

  @override
  String get wbNewBoardTitle => 'Nueva pizarra';

  @override
  String get wbBoardNameHint => 'Nombre de la pizarra';

  @override
  String get wbCreate => 'Crear';

  @override
  String get wbCancel => 'Cancelar';

  @override
  String get wbSave => 'Guardar';

  @override
  String wbEdited(String date) {
    return 'Editada el $date';
  }

  @override
  String get wbFirstTitle => 'Aún no hay pizarras';

  @override
  String get wbFirstMessage =>
      'Una pizarra contiene notas, formas, dibujos y tarjetas que apuntan a tus tareas. Crea una para pensar algo a fondo.';

  @override
  String get wbGoneTitle => 'Esta pizarra ya no está';

  @override
  String get wbGoneMessage =>
      'Se eliminó, quizá en otro dispositivo. Vuelve a la lista de pizarras.';

  @override
  String get wbCanvasLabel => 'Pizarra';

  @override
  String get wbEmptyTitle => 'Una pizarra vacía';

  @override
  String get wbEmptyMessage =>
      'Agrega una nota, una forma o una tarjeta de tarea con los botones de arriba.';

  @override
  String get wbErrorTitle => 'No se cargó la pizarra';

  @override
  String wbSummary(int elements, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      elements,
      locale: localeName,
      other: '$elements elementos',
      one: '1 elemento',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links conectores',
      one: '1 conector',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get wbKindSticky => 'Nota';

  @override
  String get wbKindText => 'Texto';

  @override
  String get wbKindRectangle => 'Rectángulo';

  @override
  String get wbKindRounded => 'Cuadro redondeado';

  @override
  String get wbKindEllipse => 'Elipse';

  @override
  String get wbKindDiamond => 'Rombo';

  @override
  String get wbKindFrame => 'Marco';

  @override
  String get wbKindStroke => 'Dibujo';

  @override
  String get wbKindConnector => 'Conector';

  @override
  String get wbKindCard => 'Tarjeta de tarea';

  @override
  String get wbAddNote => 'Agregar nota';

  @override
  String get wbAddText => 'Agregar texto';

  @override
  String get wbAddShape => 'Agregar forma';

  @override
  String get wbLinkTask => 'Vincular una tarea';

  @override
  String get wbConnect => 'Conectar con…';

  @override
  String get wbPenOn => 'Dibujar';

  @override
  String get wbPenOff => 'Dejar de dibujar';

  @override
  String get wbColour => 'Color';

  @override
  String get wbToneNeutral => 'Gris';

  @override
  String get wbToneGreen => 'Verde';

  @override
  String get wbToneYellow => 'Amarillo';

  @override
  String get wbToneBlue => 'Azul';

  @override
  String get wbToneRed => 'Rojo';

  @override
  String get wbFront => 'Traer al frente';

  @override
  String get wbBack => 'Enviar al fondo';

  @override
  String get wbDuplicate => 'Duplicar';

  @override
  String get wbDelete => 'Eliminar';

  @override
  String get wbUndo => 'Deshacer';

  @override
  String get wbRedo => 'Rehacer';

  @override
  String get wbPickFirst => 'Primero selecciona algo en la pizarra.';

  @override
  String get wbSaveImage => 'Guardar como imagen';

  @override
  String get wbSaveImageTitle => 'Guardar la pizarra como imagen';

  @override
  String get wbImageName => 'pizarra.png';

  @override
  String get wbImageSaved => 'Imagen guardada.';

  @override
  String get wbImageFailed => 'No se pudo guardar la imagen.';

  @override
  String get wbSaving => 'Guardando…';

  @override
  String get wbSaved => 'Guardado hace un momento';

  @override
  String get wbNotSaved => 'No guardado. Tu cambio se conserva aquí.';

  @override
  String get wbRetry => 'Reintentar';

  @override
  String get wbSaveFailedToast => 'No se pudo guardar ese cambio.';

  @override
  String get wbChangedElsewhere =>
      'Eso se cambió antes en otro lugar. Tu cambio no se aplicó.';

  @override
  String get wbHistoryRefused =>
      'Ese paso se omitió: el elemento cambió desde entonces.';

  @override
  String wbEditTitle(String kind) {
    return 'Editar $kind';
  }

  @override
  String get wbTextHint => 'Palabras';

  @override
  String wbConnectTitle(String from) {
    return 'Conectar $from con';
  }

  @override
  String get wbConnectNone => 'No hay nada más en la pizarra con qué conectar.';

  @override
  String get wbLinkTitle => 'Vincular una tarea';

  @override
  String get wbSearchTasks => 'Buscar tareas';

  @override
  String get wbClearSearch => 'Borrar búsqueda';

  @override
  String get wbNoTask => 'Ninguna tarea coincide.';

  @override
  String get wbTaskGone => 'Tarea no encontrada';

  @override
  String get wbMoveUndo => 'Mover';

  @override
  String get wbResizeUndo => 'Cambiar tamaño';

  @override
  String get wbEditUndo => 'Editar texto';

  @override
  String get wbDuplicateUndo => 'Duplicar';

  @override
  String get wbElementsList => 'Lista de elementos';

  @override
  String get wbElementsListTitle => 'Elementos de esta pizarra';

  @override
  String get wbElementsListEmpty => 'Aún no hay elementos en esta pizarra.';

  @override
  String wbElementPlace(String name, String x, String y, String w, String h) {
    return '$name, en $x, $y, tamaño $w por $h';
  }

  @override
  String wbConnectorLine(String from, String to) {
    return 'Conector de $from a $to';
  }

  @override
  String get kgrTitle => 'Grafo de conocimiento';

  @override
  String get kgrNotesLink => 'Notas';

  @override
  String get kgrEmptyTitle => 'Aún no hay notas que conectar';

  @override
  String get kgrEmptyMessage =>
      'Escribe algunas notas y vincúlalas entre sí, con etiquetas o con tareas. El grafo se dibuja solo a partir de esos vínculos.';

  @override
  String get kgrCanvasLabel => 'Grafo de conocimiento';

  @override
  String get kgrNothingTitle => 'No hay nada que mostrar';

  @override
  String get kgrNothingMessage =>
      'Vuelve a activar las notas o las tareas, o muestra todo.';

  @override
  String get kgrErrorTitle => 'No se cargó el grafo';

  @override
  String kgrSummary(int nodes, int links, int orphans) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes nodos',
      one: '1 nodo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links vínculos',
      one: '1 vínculo',
    );
    String _temp2 = intl.Intl.pluralLogic(
      orphans,
      locale: localeName,
      other: '$orphans sin vínculos',
      one: '1 sin vínculos',
    );
    return '$_temp0, $_temp1, $_temp2';
  }

  @override
  String kgrNodeNote(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vínculos',
      one: '1 vínculo',
    );
    return 'Nota $title, $_temp0';
  }

  @override
  String kgrNodeTask(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vínculos',
      one: '1 vínculo',
    );
    return 'Tarea $title, $_temp0';
  }

  @override
  String get kgrSearchHint => 'Buscar una nota o tarea';

  @override
  String get kgrSearchClear => 'Borrar búsqueda';

  @override
  String get kgrFind => 'Buscar';

  @override
  String get kgrClusterBy => 'Agrupar por';

  @override
  String kgrClusterButton(String cluster) {
    return 'Grupo: $cluster';
  }

  @override
  String get kgrClusterNone => 'Sin agrupar';

  @override
  String get kgrClusterTag => 'Etiqueta';

  @override
  String get kgrClusterFolder => 'Carpeta';

  @override
  String get kgrShowNotes => 'Mostrar notas';

  @override
  String get kgrShowTasks => 'Mostrar tareas';

  @override
  String get kgrOpen => 'Abrir';

  @override
  String get kgrNeighbours => 'Mostrar vecinos';

  @override
  String get kgrShowAll => 'Mostrar todo';

  @override
  String get kgrPickFirst => 'Primero selecciona una nota o tarea.';

  @override
  String kgrLocalNote(int shown, int total) {
    return 'Mostrando $shown de $total nodos alrededor del elegido.';
  }

  @override
  String get kgrLegend =>
      'Las líneas muestran los vínculos en el texto y con tareas, y las notas que comparten una etiqueta o una tarea. Por ahora, arrastrar un nodo solo lo mueve; el grafo se dibuja a partir de tus datos.';

  @override
  String get anlTitle => 'Análisis';

  @override
  String get anlSubtitle =>
      'Información de tus tareas, hábitos, tiempo de enfoque y metas.';

  @override
  String get anlPeriodControl => 'Periodo';

  @override
  String get anlPeriod7d => '7 d';

  @override
  String get anlPeriod30d => '30 d';

  @override
  String get anlPeriod90d => '90 d';

  @override
  String get anlPeriod1y => '1 a';

  @override
  String get anlPeriodCustom => 'Otro';

  @override
  String anlRange(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.yMMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString a $endString';
  }

  @override
  String anlRangeShort(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString a $endString';
  }

  @override
  String anlDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String anlWeekOf(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Semana del $dateString';
  }

  @override
  String anlMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String anlMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String anlHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String anlHour(int hour) {
    return '$hour:00';
  }

  @override
  String anlCountPercent(int count, int percent) {
    return '$count ($percent%)';
  }

  @override
  String get anlCustomTitle => 'Periodo personalizado';

  @override
  String get anlCustomStart => 'Desde';

  @override
  String get anlCustomEnd => 'Hasta';

  @override
  String get anlCustomApply => 'Aplicar';

  @override
  String get anlCustomCancel => 'Cancelar';

  @override
  String get anlCustomInvalid => 'La fecha de fin es anterior a la de inicio.';

  @override
  String get anlChooseCharts => 'Elegir gráficos';

  @override
  String get anlChooseTitle => 'Gráficos que mostrar';

  @override
  String get anlChooseBody =>
      'Desactiva los gráficos que no necesites. La elección se guarda en este dispositivo.';

  @override
  String get anlChooseShowAll => 'Mostrar todos';

  @override
  String get anlChooseDone => 'Listo';

  @override
  String get anlAllHiddenTitle => 'Todos los gráficos están ocultos';

  @override
  String get anlAllHiddenBody =>
      'Vuelve a mostrar los gráficos para ver tu análisis.';

  @override
  String anlChartErrorTitle(String chart) {
    return 'No se pudo cargar $chart';
  }

  @override
  String get anlChartErrorBody =>
      'Los demás gráficos no se ven afectados. Inténtalo de nuevo.';

  @override
  String get anlNotEnoughTitle => 'Aún no hay datos suficientes';

  @override
  String anlNotEnoughNeeds(String needs) {
    return 'Esto necesita $needs.';
  }

  @override
  String get anlShowNumbers => 'Mostrar los números';

  @override
  String get anlHideNumbers => 'Ocultar los números';

  @override
  String get anlScoreTitle => 'Puntuación de productividad';

  @override
  String anlScoreValue(int score) {
    return '$score de 100';
  }

  @override
  String anlScorePartCompletion(int percent) {
    return 'Cumplimiento $percent%';
  }

  @override
  String anlScorePartOnTime(int percent) {
    return 'A tiempo $percent%';
  }

  @override
  String anlScorePartFocus(int percent) {
    return 'Días de enfoque $percent%';
  }

  @override
  String anlScoreUp(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los $days días anteriores',
      one: 'el día anterior',
    );
    return '$points puntos más que $_temp0';
  }

  @override
  String anlScoreDown(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los $days días anteriores',
      one: 'el día anterior',
    );
    return '$points puntos menos que $_temp0';
  }

  @override
  String anlScoreSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los $days días anteriores',
      one: 'el día anterior',
    );
    return 'Igual que $_temp0';
  }

  @override
  String anlScoreNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los $days días anteriores',
      one: 'el día anterior',
    );
    return 'No hay puntuación de $_temp0 con qué comparar';
  }

  @override
  String get anlNeedsScore =>
      'tareas creadas o completadas, o sesiones de enfoque, en este periodo';

  @override
  String anlDeltaUp(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los $days días anteriores',
      one: 'el día anterior',
    );
    return '$percent% más que $_temp0';
  }

  @override
  String anlDeltaDown(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los $days días anteriores',
      one: 'el día anterior',
    );
    return '$percent% menos que $_temp0';
  }

  @override
  String anlDeltaSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los $days días anteriores',
      one: 'el día anterior',
    );
    return 'Igual que $_temp0';
  }

  @override
  String anlDeltaNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los $days días anteriores',
      one: 'el día anterior',
    );
    return 'No hay datos en $_temp0';
  }

  @override
  String get anlFigCompleted => 'Tareas completadas';

  @override
  String get anlFigRate => 'Tasa de cumplimiento';

  @override
  String get anlFigRateNeeds => 'Necesita una tarea creada en este periodo';

  @override
  String get anlFigFocus => 'Tiempo de enfoque';

  @override
  String get anlFigHabits => 'Constancia de hábitos';

  @override
  String get anlFigHabitsNeeds => 'Programa un día de hábito para ver esto';

  @override
  String get anlFigStreak => 'Racha activa';

  @override
  String get anlFigNone => 'Aún no hay';

  @override
  String anlFigDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String anlFigLongest(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'Más larga $_temp0';
  }

  @override
  String get anlTrendTitle => 'Tareas creadas y completadas';

  @override
  String get anlVelocityTitle => 'Velocidad semanal';

  @override
  String get anlVelocitySubtitle =>
      'Tareas completadas por semana, últimas 12 semanas';

  @override
  String get anlStatusTitle => 'Tareas por estado';

  @override
  String get anlPriorityTitle => 'Tareas por prioridad';

  @override
  String get anlTimePriorityTitle => 'Tiempo por prioridad';

  @override
  String get anlTimePrioritySubtitle => 'Tiempo promedio dedicado por tarea';

  @override
  String get anlEstimatesTitle => 'Estimaciones frente al tiempo dedicado';

  @override
  String get anlHeatTitle => 'Cuándo terminas las tareas';

  @override
  String get anlHeatSubtitle =>
      'Tareas completadas por día de la semana y hora del día';

  @override
  String get anlBurndownTitle => 'Tareas abiertas';

  @override
  String get anlBurndownSubtitle => 'Tareas abiertas al final de cada día';

  @override
  String get anlTimeProjectTitle => 'Tiempo por proyecto';

  @override
  String get anlTimeAreaTitle => 'Tiempo por área';

  @override
  String get anlFocusTitle => 'Tiempo de enfoque';

  @override
  String get anlHabitsTitle => 'Cumplimiento de hábitos';

  @override
  String get anlMoodTitle => 'Ánimo y productividad';

  @override
  String get anlMoodSubtitle => 'Un punto por día con registro de ánimo';

  @override
  String get anlGoalsTitle => 'Progreso de metas';

  @override
  String anlMonthlyTitle(String month) {
    return 'Informe mensual: $month';
  }

  @override
  String get anlMonthlyChooserName => 'Informe mensual';

  @override
  String get anlNeedsTrend =>
      'tareas creadas o completadas en al menos dos partes separadas de este periodo';

  @override
  String get anlNeedsVelocity =>
      'al menos una tarea completada en las últimas 12 semanas';

  @override
  String get anlNeedsStatus =>
      'al menos una tarea creada, con vencimiento o completada en este periodo';

  @override
  String get anlNeedsPriority =>
      'al menos una tarea con prioridad en este periodo';

  @override
  String get anlNeedsTimePriority =>
      'tiempo registrado en tareas que tienen prioridad';

  @override
  String get anlNeedsEstimates =>
      'tareas con estimación y con tiempo registrado';

  @override
  String get anlNeedsHeat =>
      'al menos 5 tareas completadas con hora del día registrada';

  @override
  String get anlNeedsBurndown => 'al menos una tarea abierta en este periodo';

  @override
  String get anlNeedsTimeProject =>
      'tiempo registrado en este periodo asignado a un proyecto';

  @override
  String get anlNeedsTimeArea =>
      'tiempo registrado en este periodo asignado a un área';

  @override
  String get anlNeedsFocus =>
      'al menos una sesión de enfoque terminada en este periodo';

  @override
  String get anlNeedsHabits =>
      'al menos un día de hábito programado en este periodo';

  @override
  String get anlNeedsMood =>
      'al menos 3 días con registro de ánimo y con tiempo de enfoque o una tarea completada';

  @override
  String get anlNeedsGoals =>
      'una meta con un resultado clave, en un trimestre que ya empezó';

  @override
  String anlNeedsMonthly(String month) {
    return 'algo de actividad en $month';
  }

  @override
  String get anlLegendCreated => 'Creadas';

  @override
  String get anlLegendCompleted => 'Completadas';

  @override
  String get anlLegendRemaining => 'Tareas abiertas';

  @override
  String get anlLegendIdeal => 'Ritmo ideal';

  @override
  String get anlLegendOver => 'Tardó más de lo estimado';

  @override
  String get anlLegendOnTrack => 'Más o menos lo estimado';

  @override
  String get anlLegendUnder => 'Más rápido de lo estimado';

  @override
  String get anlNoProject => 'Sin proyecto';

  @override
  String get anlNoArea => 'Sin área';

  @override
  String get anlHabitGone => 'Un hábito eliminado';

  @override
  String anlTrendSummary(int created, int completed, int rate) {
    return 'Se crearon $created tareas y se completaron $completed. De las tareas creadas en este periodo, el $rate% están completadas.';
  }

  @override
  String anlTrendRow(int created, int completed) {
    return '$created creadas, $completed completadas';
  }

  @override
  String anlVelocitySummary(String average, int current) {
    return 'Un promedio de $average tareas por semana; $current hasta ahora esta semana.';
  }

  @override
  String anlStatusSummary(int total, String breakdown) {
    return '$total tareas: $breakdown.';
  }

  @override
  String anlTimePriorityRow(String average, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    return '$average en promedio, $_temp0';
  }

  @override
  String anlEstimatesSummary(
      int total, String estimated, String spent, int accuracy) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total tareas',
      one: '1 tarea',
    );
    return '$_temp0 con estimación: $estimated planeadas, $spent dedicadas, precisión $accuracy%.';
  }

  @override
  String get anlEstimatesVariance => 'Tiempo dedicado frente a la estimación';

  @override
  String get anlEstimatesNoVariance => 'Exactamente lo estimado';

  @override
  String anlEstimatesOver(String time) {
    return '$time de más';
  }

  @override
  String anlEstimatesUnder(String time) {
    return '$time de menos';
  }

  @override
  String anlHeatSummary(int total, String day, String hour) {
    return '$total tareas completadas. La mayoría el $day, alrededor de las $hour.';
  }

  @override
  String anlBurndownSummary(int first, int last) {
    return 'Las tareas abiertas pasaron de $first a $last durante el periodo.';
  }

  @override
  String anlBurndownRow(int remaining, int ideal) {
    return '$remaining abiertas, ideal $ideal';
  }

  @override
  String anlFocusSummary(String total, int sessions, int days, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sesiones',
      one: '1 sesión',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$total de enfoque en $_temp0 durante $_temp1, $average por sesión.';
  }

  @override
  String get anlFocusTotal => 'Tiempo total de enfoque';

  @override
  String get anlFocusSessions => 'Sesiones';

  @override
  String get anlFocusActiveDays => 'Días con enfoque';

  @override
  String get anlFocusAverageDay => 'Promedio en un día con enfoque';

  @override
  String get anlFocusBestDay => 'Mejor día';

  @override
  String get anlFocusBestWeekday => 'Mejor día de la semana';

  @override
  String anlHabitRow(int percent, int done, int eligible) {
    return '$percent% ($done de $eligible)';
  }

  @override
  String anlHabitsSummary(int percent, int done, int eligible) {
    return '$percent% de los días de hábito programados hechos: $done de $eligible. Los días omitidos no se cuentan.';
  }

  @override
  String get anlMoodStrongPositive =>
      'El ánimo y la productividad suben juntos con fuerza';

  @override
  String get anlMoodModeratePositive =>
      'El ánimo y la productividad tienden a subir juntos';

  @override
  String get anlMoodWeak =>
      'El ánimo y la productividad muestran poca relación';

  @override
  String get anlMoodModerateNegative =>
      'La productividad tiende a ser mayor en los días de menor ánimo';

  @override
  String get anlMoodStrongNegative =>
      'La productividad es claramente mayor en los días de menor ánimo';

  @override
  String anlMoodSummary(String strength, String r, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$strength (correlación $r) en $_temp0.';
  }

  @override
  String anlMoodRow(int mood, int productivity, String focus, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tareas',
      one: '1 tarea',
    );
    return 'Ánimo $mood, puntuación $productivity ($focus de enfoque, $_temp0)';
  }

  @override
  String get anlGoalOnTrack => 'va bien';

  @override
  String get anlGoalBehind => 'va atrasada';

  @override
  String anlGoalRow(int percent, String state) {
    return '$percent%, $state';
  }

  @override
  String anlGoalDetail(int progress, int time, int projected, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'quedan $days días',
      one: 'queda 1 día',
    );
    return '$progress% hecho, $time% del tiempo usado, rumbo a $projected%, $_temp0';
  }

  @override
  String get anlMonthlyCreated => 'Tareas creadas';

  @override
  String get anlMonthlyCompleted => 'Tareas completadas';

  @override
  String get anlMonthlyFocus => 'Enfoque';

  @override
  String anlMonthlyFocusValue(String time, int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sesiones',
      one: '1 sesión',
    );
    return '$time en $_temp0';
  }

  @override
  String get anlMonthlyMood => 'Ánimo promedio';

  @override
  String anlMonthlyMoodValue(String average, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$average durante $_temp0';
  }

  @override
  String get anlMonthlyHabits => 'Hábitos hechos';

  @override
  String anlMonthlyCategory(String category) {
    return 'Categoría: $category';
  }

  @override
  String anlMonthlySummary(int completed, int created) {
    return '$completed tareas completadas y $created creadas.';
  }

  @override
  String anlSpokenFigure(String label, String value) {
    return '$label: $value';
  }

  @override
  String anlSpokenFigureNote(String label, String value, String note) {
    return '$label: $value. $note';
  }

  @override
  String anlSpokenScore(
      String title, String score, String parts, String compare) {
    return '$title: $score. $parts. $compare';
  }

  @override
  String get anlActivityLink => 'Registro de actividad';

  @override
  String get anlPaletteCommand => 'Análisis';

  @override
  String get actlogTitle => 'Registro de actividad';

  @override
  String get actlogSubtitle =>
      'Lo que creaste, completaste, cambiaste, eliminaste y restauraste en este dispositivo.';

  @override
  String get actlogCreated => 'Creado';

  @override
  String get actlogCompleted => 'Completado';

  @override
  String get actlogUpdated => 'Actualizado';

  @override
  String get actlogDeleted => 'Eliminado';

  @override
  String get actlogRestored => 'Restaurado';

  @override
  String get actlogTypeTask => 'Tarea';

  @override
  String get actlogTypeHabit => 'Hábito';

  @override
  String get actlogTypeProject => 'Proyecto';

  @override
  String get actlogTypeSprint => 'Sprint';

  @override
  String get actlogTypeOther => 'Elemento';

  @override
  String get actlogRangeLabel => 'Hasta cuándo atrás';

  @override
  String get actlogRange7 => '7 días';

  @override
  String get actlogRange30 => '30 días';

  @override
  String get actlogRange90 => '90 días';

  @override
  String get actlogRangeAll => 'Todo';

  @override
  String get actlogSearchHint => 'Buscar por nombre';

  @override
  String get actlogSearchClear => 'Borrar búsqueda';

  @override
  String actlogChipCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String actlogTotal(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total registros',
      one: '1 registro',
      zero: 'Sin registros',
    );
    return '$_temp0';
  }

  @override
  String get actlogEmptyTitle => 'No hay actividad registrada';

  @override
  String get actlogEmptyBody =>
      'Cuando creas, completas, cambias o eliminas una tarea, aparece una línea aquí.';

  @override
  String get actlogEmptyAction => 'Ir a Tareas';

  @override
  String get actlogNoMatchTitle => 'Ningún registro coincide';

  @override
  String get actlogNoMatchBody =>
      'Cambia los filtros o la búsqueda para ver más.';

  @override
  String get actlogClearFilters => 'Borrar filtros';

  @override
  String actlogTruncated(int limit) {
    return 'Mostrando los $limit registros más recientes. Elige un periodo más corto para ver el resto.';
  }

  @override
  String get actlogToday => 'Hoy';

  @override
  String get actlogYesterday => 'Ayer';

  @override
  String actlogDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String actlogDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros',
      one: '1 registro',
    );
    return '$_temp0';
  }

  @override
  String actlogRow(String action, String type) {
    return '$action · $type';
  }

  @override
  String actlogTime(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String get actlogUntitled => 'Sin título';

  @override
  String get actlogGone => 'Ya no existe';

  @override
  String actlogSpoken(String action, String type, String name, String time) {
    return '$action $type $name, $time';
  }

  @override
  String actlogSpokenGone(
      String action, String type, String name, String time) {
    return '$action $type $name, $time. Ya no existe.';
  }

  @override
  String get actlogClearOld => 'Borrar registros antiguos';

  @override
  String get actlogClearTitle => 'Borrar registros antiguos';

  @override
  String get actlogClearBody =>
      'Elimina registros del historial. Las tareas, los hábitos y los proyectos que mencionan no se tocan. No se puede deshacer.';

  @override
  String get actlogClearAge => 'Anteriores a';

  @override
  String actlogClearDays(int days) {
    return '$days días';
  }

  @override
  String actlogClearCount(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminarán $count registros anteriores al $dateString.',
      one: 'Se eliminará 1 registro anterior al $dateString.',
      zero: 'Nada es anterior al $dateString.',
    );
    return '$_temp0';
  }

  @override
  String get actlogClearNothing => 'No hay registros tan antiguos.';

  @override
  String get actlogClearCancel => 'Cancelar';

  @override
  String get actlogClearConfirm => 'Borrar registros';

  @override
  String actlogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se borraron $count registros.',
      one: 'Se borró 1 registro.',
    );
    return '$_temp0';
  }

  @override
  String get actlogPaletteCommand => 'Registro de actividad';

  @override
  String get autoTitle => 'Automatizaciones';

  @override
  String get autoSubtitle =>
      'Reglas que actúan sobre tus tareas por ti y recordatorios que suenan según un horario.';

  @override
  String get autoPaletteCommand => 'Automatizaciones';

  @override
  String get autoTabsLabel => 'Secciones de automatizaciones';

  @override
  String get autoTabRules => 'Reglas';

  @override
  String get autoTabScheduled => 'Programadas';

  @override
  String get autoTabLogs => 'Registro de ejecuciones';

  @override
  String get autoCancel => 'Cancelar';

  @override
  String get autoSave => 'Guardar';

  @override
  String get autoSaving => 'Guardando';

  @override
  String get autoNoOptions => 'Sin opciones';

  @override
  String get autoUnnamed => 'Regla sin nombre';

  @override
  String get autoSampleTask => 'Tarea de ejemplo';

  @override
  String get autoNotifyDefaultBody => 'Se ejecutó una regla de automatización.';

  @override
  String get autoTrigStatus => 'Una tarea cambia de estado';

  @override
  String get autoTrigDue => 'Llega una fecha de vencimiento';

  @override
  String get autoTrigDaysBefore =>
      'Unos días antes de una fecha de vencimiento';

  @override
  String get autoTrigTime => 'Una hora del día';

  @override
  String get autoTrigCompleted => 'Se completa una tarea';

  @override
  String get autoTrigCreated => 'Se crea una tarea';

  @override
  String get autoActKindPriority => 'Cambiar la prioridad';

  @override
  String get autoActKindStatus => 'Cambiar el estado';

  @override
  String get autoActKindTag => 'Agregar una etiqueta';

  @override
  String get autoActKindNotify => 'Enviar una notificación';

  @override
  String get autoActKindCreate => 'Crear una tarea';

  @override
  String get autoActKindSection => 'Mover a una sección';

  @override
  String get autoActKindArchive => 'Archivar la tarea';

  @override
  String get autoFieldPriority => 'prioridad';

  @override
  String get autoFieldStatus => 'estado';

  @override
  String get autoFieldCategory => 'categoría';

  @override
  String get autoFieldTags => 'etiquetas';

  @override
  String get autoFieldDue => 'fecha de vencimiento';

  @override
  String get autoFieldProject => 'proyecto';

  @override
  String get autoFieldSection => 'sección';

  @override
  String get autoFieldAssignee => 'responsable';

  @override
  String get autoOpIs => 'es';

  @override
  String get autoOpIsNot => 'no es';

  @override
  String get autoOpContains => 'contiene';

  @override
  String get autoOpBefore => 'es anterior a';

  @override
  String get autoOpAfter => 'es posterior a';

  @override
  String get autoOpEmpty => 'está vacío';

  @override
  String get autoOpNotEmpty => 'está definido';

  @override
  String get autoAnyStatus => 'Cualquier estado';

  @override
  String get autoDaysEvery => 'Todos los días';

  @override
  String get autoDaysWeekdays => 'Cada día laborable';

  @override
  String get autoDaysWeekend => 'Cada fin de semana';

  @override
  String autoDaysList(String days) {
    return 'Cada $days';
  }

  @override
  String get autoSumStatusAny => 'Cuando cambia el estado de una tarea';

  @override
  String autoSumStatusFrom(String from) {
    return 'Cuando el estado de una tarea cambia desde $from';
  }

  @override
  String autoSumStatusTo(String to) {
    return 'Cuando el estado de una tarea cambia a $to';
  }

  @override
  String autoSumStatusFromTo(String from, String to) {
    return 'Cuando el estado de una tarea cambia de $from a $to';
  }

  @override
  String get autoSumDue => 'Cuando llega la fecha de vencimiento de una tarea';

  @override
  String autoSumDaysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'Cuando una tarea vence en $_temp0';
  }

  @override
  String autoSumTime(String days, String time) {
    return '$days a las $time';
  }

  @override
  String get autoSumCompleted => 'Cuando se completa una tarea';

  @override
  String get autoSumCreated => 'Cuando se crea una tarea';

  @override
  String autoCondIs(String field, String value) {
    return '$field es $value';
  }

  @override
  String autoCondIsNot(String field, String value) {
    return '$field no es $value';
  }

  @override
  String autoCondContains(String field, String value) {
    return '$field contiene $value';
  }

  @override
  String autoCondBefore(String field, String value) {
    return '$field es anterior a $value';
  }

  @override
  String autoCondAfter(String field, String value) {
    return '$field es posterior a $value';
  }

  @override
  String autoCondEmpty(String field) {
    return '$field está vacío';
  }

  @override
  String autoCondSet(String field) {
    return '$field está definido';
  }

  @override
  String autoCondTagsInclude(String value) {
    return 'las etiquetas incluyen $value';
  }

  @override
  String get autoCondNoTags => 'no hay etiquetas';

  @override
  String get autoCondHasTags => 'hay etiquetas';

  @override
  String get autoValToday => 'hoy';

  @override
  String autoValInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'en $n días',
      one: 'en 1 día',
    );
    return '$_temp0';
  }

  @override
  String autoValDaysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'hace $n días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String autoActPriority(String value) {
    return 'definir la prioridad como $value';
  }

  @override
  String autoActStatus(String value) {
    return 'definir el estado como $value';
  }

  @override
  String autoActTag(String tag) {
    return 'agregar la etiqueta \"$tag\"';
  }

  @override
  String get autoActNotify => 'enviar una notificación';

  @override
  String autoActNotifyMessage(String message) {
    return 'enviar una notificación que diga \"$message\"';
  }

  @override
  String autoActCreate(String title) {
    return 'crear la tarea \"$title\"';
  }

  @override
  String autoActCreateDue(String title, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'crear la tarea \"$title\" que vence en $_temp0';
  }

  @override
  String get autoActSection => 'moverla a una sección';

  @override
  String get autoActArchive => 'archivarla';

  @override
  String get autoNoActionYet => '(aún sin acción)';

  @override
  String autoSumRule(String trigger, String actions) {
    return '$trigger, entonces $actions.';
  }

  @override
  String autoSumRuleIf(String trigger, String conditions, String actions) {
    return '$trigger, si $conditions, entonces $actions.';
  }

  @override
  String get autoAndJoin => ' y';

  @override
  String autoJoinLast(String head, String last) {
    return '$head y $last';
  }

  @override
  String get autoIssueNameEmpty => 'Ponle un nombre a la regla.';

  @override
  String autoIssueNameLong(int max) {
    return 'Usa un nombre de $max caracteres como máximo.';
  }

  @override
  String get autoIssueNoActions => 'Agrega al menos una acción.';

  @override
  String autoIssueTooManyActions(int max) {
    return 'Una regla puede tener como máximo $max acciones.';
  }

  @override
  String autoIssueTooManyConditions(int max) {
    return 'Una regla puede tener como máximo $max condiciones.';
  }

  @override
  String get autoIssueDays => 'Elige un número de días entre 1 y 365.';

  @override
  String get autoIssueTime => 'Elige una hora del día.';

  @override
  String get autoIssueWeekday =>
      'Los días de la semana van de lunes a domingo.';

  @override
  String get autoIssueSameStatus =>
      'El estado de origen y el de destino son el mismo, así que esto nunca cambiaría nada.';

  @override
  String get autoIssueTimeNeedsTask =>
      'Una hora del día no tiene tarea, así que no puede cambiar ninguna. Usa \"Crear una tarea\" o \"Enviar una notificación\".';

  @override
  String get autoIssueTimeConditions =>
      'Una hora del día no tiene tarea que revisar, así que no puede tener condiciones.';

  @override
  String get autoIssueOpNotAllowed =>
      'Una condición usa una comparación que no se aplica a su campo.';

  @override
  String get autoIssueValueMissing => 'Escribe un valor para la condición.';

  @override
  String get autoIssueValueInvalid =>
      'Una condición tiene un valor que no es válido para su campo.';

  @override
  String get autoIssueActionParam =>
      'A una acción le falta lo que necesita: una etiqueta o un título.';

  @override
  String get autoIssueDuplicate => 'La misma acción aparece dos veces.';

  @override
  String get autoIssueConflict =>
      'Dos acciones definen el mismo campo con valores distintos. Gana la última.';

  @override
  String get autoLoopSelfShort => 'Esta regla puede activarse a sí misma.';

  @override
  String get autoLoopCycleShort =>
      'Esta regla puede activar otras reglas que a su vez la activan.';

  @override
  String get autoLoopTitle => 'Esta regla podría entrar en bucle';

  @override
  String autoLoopSelf(String name) {
    return '\"$name\" puede activarse a sí misma: su acción provoca el evento que la inicia. Se ejecuta una vez y se detiene la segunda, pero probablemente no hace lo que pretendes.';
  }

  @override
  String autoLoopCycle(String names) {
    return 'Estas reglas pueden activarse entre sí en círculo: $names. Cada una se ejecuta una vez y la cadena se detiene, pero el resultado depende de cuál se ejecute primero.';
  }

  @override
  String get autoLoopAck =>
      'Entiendo que esta regla puede activarse a sí misma y quiero guardarla de todos modos';

  @override
  String get autoNeedAck =>
      'Marca que entiendes la advertencia de bucle para guardar.';

  @override
  String get autoSkipDisabled => 'La regla está desactivada.';

  @override
  String get autoSkipConditions => 'La tarea no cumple las condiciones.';

  @override
  String get autoSkipDepth =>
      'Detenida: las reglas ya se habían activado entre sí tres veces seguidas.';

  @override
  String get autoSkipChain =>
      'Detenida: esta regla ya se había ejecutado en esta cadena, que es como se ve un bucle.';

  @override
  String get autoSkipEvent => 'Esta regla ya se ejecutó para este evento.';

  @override
  String get autoSkipRuleRate =>
      'Esta regla se ha ejecutado demasiadas veces en poco tiempo.';

  @override
  String get autoSkipRate =>
      'Las reglas se han ejecutado demasiadas veces en poco tiempo.';

  @override
  String get autoSkipNoTask =>
      'El evento no tiene una tarea sobre la que actuar.';

  @override
  String get autoHealthUnknown => 'Aún sin ejecuciones';

  @override
  String get autoHealthHealthy => 'Sana';

  @override
  String get autoHealthDegraded => 'Algunas ejecuciones recientes fallaron';

  @override
  String get autoHealthFailing => 'Fallando';

  @override
  String autoHealthLine(String health) {
    return 'Estado: $health';
  }

  @override
  String get autoStatusSuccess => 'Correcta';

  @override
  String get autoStatusFailed => 'Fallida';

  @override
  String get autoNewRule => 'Nueva regla';

  @override
  String get autoEmptyTitle => 'Aún no hay reglas';

  @override
  String get autoEmptyBody =>
      'Una regla vigila algo en tus tareas y actúa en consecuencia, para que tú no tengas que hacerlo. Por ejemplo, etiquetar cada tarea completada o subir la prioridad de una tarea el día antes de que venza.';

  @override
  String get autoEmptyExamples => 'Empezar con un ejemplo';

  @override
  String autoRulesCounts(int active, int failures) {
    String _temp0 = intl.Intl.pluralLogic(
      active,
      locale: localeName,
      other: '$active reglas activas',
      one: '1 regla activa',
    );
    String _temp1 = intl.Intl.pluralLogic(
      failures,
      locale: localeName,
      other: '$failures fallos en los últimos 7 días',
      one: '1 fallo en los últimos 7 días',
      zero: 'sin fallos en los últimos 7 días',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String autoFailingTitle(String name) {
    return '\"$name\" sigue fallando';
  }

  @override
  String get autoFailingBody =>
      'Sus últimas tres ejecuciones fallaron. Mira el registro de ejecuciones para ver por qué y luego arregla o desactiva la regla.';

  @override
  String get autoViewLogs => 'Ver el registro';

  @override
  String get autoColRule => 'Regla';

  @override
  String get autoColRuns => 'Ejecuciones';

  @override
  String get autoColLastRun => 'Última ejecución';

  @override
  String get autoColHealth => 'Estado';

  @override
  String get autoNeverRan => 'Nunca ejecutada';

  @override
  String autoLastRun(DateTime date, DateTime time, String status) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString, $status';
  }

  @override
  String autoRunsLine(int count, String last) {
    return 'Ejecuciones: $count. Última ejecución: $last';
  }

  @override
  String autoTestRule(String name) {
    return 'Probar $name';
  }

  @override
  String autoEditRule(String name) {
    return 'Editar $name';
  }

  @override
  String autoDuplicateRule(String name) {
    return 'Duplicar $name';
  }

  @override
  String autoMoveUp(String name) {
    return 'Subir $name';
  }

  @override
  String autoMoveDown(String name) {
    return 'Bajar $name';
  }

  @override
  String autoLogsOf(String name) {
    return 'Registro de ejecuciones de $name';
  }

  @override
  String autoDeleteRule(String name) {
    return 'Eliminar $name';
  }

  @override
  String autoDeleteTitle(String name) {
    return '¿Eliminar \"$name\"?';
  }

  @override
  String get autoDeleteBody =>
      'La regla deja de ejecutarse. Su registro de ejecuciones se queda. Puedes deshacerlo durante un rato.';

  @override
  String get autoDeleteConfirm => 'Eliminar';

  @override
  String autoDeleted(String name) {
    return '\"$name\" eliminada.';
  }

  @override
  String autoDuplicated(String name) {
    return 'Se copió \"$name\". La copia está desactivada hasta que la actives.';
  }

  @override
  String get autoBuilderTitleNew => 'Nueva regla';

  @override
  String get autoBuilderTitleEdit => 'Editar regla';

  @override
  String get autoBuilderSubtitle =>
      'Elige qué inicia la regla, qué debe cumplirse y qué sucede.';

  @override
  String get autoBuilderGoneTitle => 'Esta regla ya no existe';

  @override
  String get autoBuilderGoneBody =>
      'Se eliminó, posiblemente en otro dispositivo.';

  @override
  String get autoBuilderBack => 'Volver a automatizaciones';

  @override
  String get autoName => 'Nombre de la regla';

  @override
  String get autoNameHint => 'Por ejemplo: Etiquetar tareas terminadas';

  @override
  String get autoEnabled => 'Activada';

  @override
  String get autoSecTrigger => 'Disparador';

  @override
  String get autoSecTriggerHint => 'Elige qué evento inicia esta regla.';

  @override
  String get autoSecConditions => 'Condiciones';

  @override
  String get autoSecConditionsHint =>
      'Se ejecuta solo cuando esto se cumple. Opcional.';

  @override
  String get autoSecActions => 'Acciones';

  @override
  String get autoSecActionsHint => 'Elige qué sucede.';

  @override
  String get autoSecReview => 'Revisión';

  @override
  String autoStepLabel(int step, int total, String name) {
    return 'Paso $step de $total: $name';
  }

  @override
  String get autoStepBack => 'Atrás';

  @override
  String get autoStepNext => 'Siguiente';

  @override
  String get autoTriggerEvent => 'Evento';

  @override
  String get autoTrigFrom => 'Desde el estado';

  @override
  String get autoTrigTo => 'Al estado';

  @override
  String get autoTrigDays => 'Días antes de la fecha de vencimiento';

  @override
  String get autoTrigAt => 'Hora';

  @override
  String get autoTrigOnDays => 'En estos días';

  @override
  String get autoTrigDaysHint => 'Si no eliges ningún día, es todos los días.';

  @override
  String get autoTrigDueNote =>
      'Se ejecuta el día en que llega la fecha de vencimiento de una tarea, para las tareas que siguen abiertas.';

  @override
  String get autoTrigCompletedNote =>
      'Se ejecuta cuando una tarea se marca como completada, sin importar dónde se creó.';

  @override
  String get autoTrigCreatedNote =>
      'Se ejecuta cuando se crea una tarea en este dispositivo.';

  @override
  String get autoCondNone =>
      'Sin condiciones: la regla se ejecuta para cada tarea que encuentre el disparador.';

  @override
  String get autoCondTimeNote =>
      'Una hora del día no tiene tarea que revisar, así que no puede tener condiciones.';

  @override
  String get autoCondAdd => 'Agregar una condición';

  @override
  String get autoCondAnd => 'Y';

  @override
  String get autoCondField => 'Campo';

  @override
  String get autoCondOperator => 'Comparación';

  @override
  String get autoCondValue => 'Valor';

  @override
  String get autoCondRemove => 'Quitar esta condición';

  @override
  String get autoChooseProject => 'Elige un proyecto';

  @override
  String get autoNoProjects => 'Aún no hay proyectos';

  @override
  String get autoValAheadOption => 'Dentro de unos días';

  @override
  String get autoValBehindOption => 'Hace unos días';

  @override
  String get autoValDateOption => 'En una fecha';

  @override
  String get autoValDays => 'Número de días';

  @override
  String get autoActAdd => 'Agregar una acción';

  @override
  String get autoActKind => 'Acción';

  @override
  String get autoActRemove => 'Quitar esta acción';

  @override
  String get autoActNoSections =>
      'Mover a una sección no está disponible: esta versión no tiene secciones.';

  @override
  String get autoActNeedsTask => 'Una hora del día no tiene tarea que cambiar.';

  @override
  String get autoParamPriority => 'Prioridad';

  @override
  String get autoParamStatus => 'Estado';

  @override
  String get autoParamTag => 'Etiqueta';

  @override
  String get autoParamMessage => 'Mensaje';

  @override
  String get autoParamMessageHint => 'Lo que dice la notificación';

  @override
  String get autoParamTitle => 'Título de la nueva tarea';

  @override
  String get autoParamDueIn => 'Vence en días';

  @override
  String get autoParamDueInHint =>
      'Déjalo vacío para no poner fecha de vencimiento.';

  @override
  String get autoSummaryTitle => 'Resumen de la regla';

  @override
  String get autoTestCardTitle => 'Probar y validar';

  @override
  String get autoTestCardBody =>
      'Mira a cuántas tareas afectaría la regla y qué haría con un evento de ejemplo. No se cambia nada.';

  @override
  String autoPreviewCount(int matching, int considered) {
    String _temp0 = intl.Intl.pluralLogic(
      considered,
      locale: localeName,
      other: '$considered tareas encajan',
      one: '1 tarea encaja',
    );
    return '$_temp0 con el disparador ahora mismo; la regla actuaría sobre $matching.';
  }

  @override
  String get autoPreviewTime =>
      'Una hora del día no tiene tarea, así que no hay nada que contar.';

  @override
  String get autoTestButton => 'Probar la regla';

  @override
  String get autoTestNeedsValid => 'Primero arregla los problemas de la regla.';

  @override
  String autoSaved(String name) {
    return '\"$name\" guardada.';
  }

  @override
  String get autoSaveFailed => 'No se pudo guardar la regla.';

  @override
  String get autoRecentRuns => 'Ejecuciones recientes';

  @override
  String get autoRecentNone => 'Esta regla aún no se ha ejecutado.';

  @override
  String get autoTestTitle => 'Resultado de la prueba';

  @override
  String get autoTestClose => 'Cerrar';

  @override
  String autoTestEvent(String trigger, String title) {
    return 'Evento de prueba: $trigger, para la tarea \"$title\".';
  }

  @override
  String autoTestEventTime(String trigger, String day) {
    return 'Evento de prueba: $trigger$day.';
  }

  @override
  String autoTestOnDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return ' el $dateString';
  }

  @override
  String get autoTestSynthetic =>
      'No tienes tareas, así que se usó una tarea de ejemplo inventada.';

  @override
  String autoTestWouldRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Este evento ejecutaría $count acciones.',
      one: 'Este evento ejecutaría 1 acción.',
    );
    return '$_temp0';
  }

  @override
  String get autoTestWouldNotRun =>
      'Esta regla no se ejecutaría para este evento.';

  @override
  String get autoTestThisRule => 'Esta regla';

  @override
  String get autoTestChanged => 'cambiaría la tarea';

  @override
  String get autoTestNoChange => 'nada que cambiar';

  @override
  String autoTestNotify(String text) {
    return 'notificaría: $text';
  }

  @override
  String get autoTestNotifyDefault => 'notificaría';

  @override
  String autoTestCreated(String title) {
    return 'crearía \"$title\"';
  }

  @override
  String get autoTestAlreadyCreated => 'ya creada';

  @override
  String get autoTestLoopGuard =>
      'Algunas reglas se detuvieron para evitar un bucle: ya se habían ejecutado en esta cadena.';

  @override
  String get autoTestTruncated =>
      'La prueba se detuvo antes de tiempo porque la cadena de reglas era muy larga.';

  @override
  String get autoTestNothingWritten => 'No se cambió ni se envió nada.';

  @override
  String get autoLogDryRun => 'Ejecución de prueba';

  @override
  String get autoLogNothing => 'Nada que cambiar.';

  @override
  String get autoLogAlready => 'Ya creada.';

  @override
  String get autoLogArchived => 'Tarea archivada.';

  @override
  String get autoLogNotifyOff =>
      'Las notificaciones están desactivadas para TaskFlow, así que no se mostró la notificación.';

  @override
  String get autoLogNoSections =>
      'Mover a una sección no está disponible en esta versión.';

  @override
  String autoLogNotified(String text) {
    return 'Notificado: $text';
  }

  @override
  String autoLogTagged(String tag) {
    return 'Se agregó la etiqueta \"$tag\".';
  }

  @override
  String autoLogCreated(String title) {
    return 'Se creó la tarea \"$title\".';
  }

  @override
  String autoLogPriority(String value) {
    return 'Prioridad definida como $value.';
  }

  @override
  String autoLogStatus(String value) {
    return 'Estado definido como $value.';
  }

  @override
  String get autoLogFailed => 'La acción no se pudo ejecutar.';

  @override
  String get autoPrimaryTitle =>
      'Dónde se ejecutan los disparadores programados y las reglas con hora';

  @override
  String get autoPrimaryToggle => 'Ejecutarlos en este dispositivo';

  @override
  String get autoPrimaryOn =>
      'Este es el dispositivo de automatización: ejecuta las reglas con hora, las fechas de vencimiento y los disparadores programados mientras TaskFlow está abierto. Solo uno de tus dispositivos debería hacerlo.';

  @override
  String get autoPrimaryOff =>
      'Otro dispositivo ejecuta las reglas con hora y los disparadores programados. No se activarán aquí.';

  @override
  String get autoOpenOnlyNote =>
      'Se activan solo mientras TaskFlow está abierto en ese dispositivo.';

  @override
  String get autoNotifyOffTitle => 'Las notificaciones están desactivadas';

  @override
  String get autoNotifyOffBody =>
      'Los disparadores y las acciones de notificación no pueden mostrar nada hasta que se permitan las notificaciones de TaskFlow.';

  @override
  String get autoNotifyOffAction => 'Ajustes de notificaciones';

  @override
  String get autoSchedNew => 'Nuevo disparador programado';

  @override
  String get autoSchedEmptyTitle => 'No hay disparadores programados';

  @override
  String get autoSchedEmptyBody =>
      'Un disparador programado muestra un mensaje a la hora que elijas, todos los días o en los días que escojas. Por ejemplo, un recordatorio de revisión a las 17:00 los días laborables.';

  @override
  String autoSchedWhen(String frequency, String time) {
    return '$frequency a las $time';
  }

  @override
  String get autoSchedNeverFired => 'No se ha activado en este dispositivo';

  @override
  String autoSchedLastFired(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Última activación en este dispositivo: $dateString';
  }

  @override
  String get autoSchedNotHere =>
      'No se activa en este dispositivo: otro dispositivo ejecuta los disparadores programados.';

  @override
  String get autoSchedNoPermission =>
      'No puede mostrar su mensaje: las notificaciones están desactivadas para TaskFlow.';

  @override
  String autoSchedTest(String name) {
    return 'Probar $name ahora';
  }

  @override
  String autoSchedEdit(String name) {
    return 'Editar $name';
  }

  @override
  String autoSchedDelete(String name) {
    return 'Eliminar $name';
  }

  @override
  String autoSchedDeleteTitle(String name) {
    return '¿Eliminar \"$name\"?';
  }

  @override
  String get autoSchedDeleteBody =>
      'Deja de activarse. Puedes deshacerlo durante un rato.';

  @override
  String autoSchedDeleted(String name) {
    return '\"$name\" eliminado.';
  }

  @override
  String get autoSchedTested => 'Notificación de prueba enviada.';

  @override
  String get autoSchedTestFailed => 'No se pudo enviar la notificación.';

  @override
  String get autoSchedFormNew => 'Nuevo disparador programado';

  @override
  String get autoSchedFormEdit => 'Editar disparador programado';

  @override
  String get autoSchedTime => 'Hora';

  @override
  String get autoSchedFrequency => 'Se repite';

  @override
  String get autoSchedChosen => 'En días elegidos';

  @override
  String get autoSchedMessage => 'Mensaje';

  @override
  String get autoSchedMessageHint => 'Lo que dice la notificación';

  @override
  String get autoSchedNameRequired => 'Ponle un nombre al disparador.';

  @override
  String get autoSchedDaysRequired => 'Elige al menos un día.';

  @override
  String get autoLogsRule => 'Regla';

  @override
  String get autoLogsAllRules => 'Todas las reglas';

  @override
  String get autoLogsStatus => 'Resultado';

  @override
  String get autoLogsAll => 'Todos';

  @override
  String get autoLogsClear => 'Borrar registros antiguos';

  @override
  String get autoLogsExport => 'Exportar registro';

  @override
  String get autoLogsExportName => 'registro-automatizaciones.csv';

  @override
  String get autoLogsExportNothing => 'No hay nada que exportar.';

  @override
  String autoLogsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se exportaron $count registros.',
      one: 'Se exportó 1 registro.',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsExportFailed => 'No se pudo exportar el registro.';

  @override
  String get autoLogsEmptyTitle =>
      'Aún no se ha ejecutado ninguna automatización';

  @override
  String get autoLogsEmptyBody =>
      'Cuando se ejecuta una regla, aquí se lista lo que hizo.';

  @override
  String get autoLogsNoMatchTitle => 'Ningún registro coincide';

  @override
  String get autoLogsNoMatchBody =>
      'Cambia la regla o el resultado para ver más.';

  @override
  String get autoLogsClearFilters => 'Borrar filtros';

  @override
  String autoLogsTruncated(int shown, int total) {
    return 'Mostrando los $shown más recientes de $total registros. Elige una regla para ver menos.';
  }

  @override
  String autoLogTask(String title) {
    return 'Tarea: $title';
  }

  @override
  String get autoLogTaskGone => 'La tarea ya no existe';

  @override
  String autoLogTime(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString';
  }

  @override
  String get autoLogsClearTitle => 'Borrar registros antiguos';

  @override
  String get autoLogsClearBody =>
      'Elimina los registros más antiguos del historial de ejecuciones. La última semana siempre se conserva, porque las reglas leen las ejecuciones recientes para no ejecutarse dos veces. No se puede deshacer.';

  @override
  String get autoLogsClearAge => 'Anteriores a';

  @override
  String autoLogsClearDays(int days) {
    return '$days días';
  }

  @override
  String autoLogsClearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminarán $count registros.',
      one: 'Se eliminará 1 registro.',
      zero: 'Ningún registro es tan antiguo.',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsClearNothing => 'No hay registros tan antiguos.';

  @override
  String get autoLogsClearConfirm => 'Borrar registros';

  @override
  String autoLogsCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se borraron $count registros.',
      one: 'Se borró 1 registro.',
    );
    return '$_temp0';
  }

  @override
  String get autoCsvTime => 'Hora';

  @override
  String get autoCsvRule => 'Regla';

  @override
  String get autoCsvStatus => 'Resultado';

  @override
  String get autoCsvMessage => 'Qué pasó';

  @override
  String get autoCsvTask => 'ID de tarea';

  @override
  String get autoTplTagDoneTitle => 'Etiquetar tareas terminadas';

  @override
  String get autoTplTagDoneBody =>
      'Cuando se completa una tarea, agregarle una etiqueta.';

  @override
  String get autoTplTagDoneTag => 'Hecha';

  @override
  String get autoTplDueTitle => 'Subir la prioridad el día antes';

  @override
  String get autoTplDueBody =>
      'Un día antes de que venza una tarea, ponerla en prioridad muy alta.';

  @override
  String get autoTplReviewTitle => 'Recordatorio de revisión';

  @override
  String get autoTplReviewBody =>
      'Los días laborables a las 17:00, recordarme que repase el día.';

  @override
  String get autoTplReviewMessage => 'Repasa tu día';

  @override
  String get autoTplFollowTitle => 'Dar seguimiento al completar';

  @override
  String get autoTplFollowBody =>
      'Cuando se completa una tarea, crear una tarea de seguimiento que venza en una semana.';

  @override
  String get autoTplFollowTask => 'Dar seguimiento';

  @override
  String get dashwCustomise => 'Personalizar';

  @override
  String get dashwDone => 'Listo';

  @override
  String get dashwEditHint =>
      'Organiza los widgets en Hoy. Los widgets ocultos se quedan aquí para que puedas volver a mostrarlos.';

  @override
  String get dashwNothingTitle => 'Todos los widgets están ocultos';

  @override
  String get dashwNothingBody =>
      'Elige Personalizar para volver a mostrarlos o agregar uno.';

  @override
  String get dashwAdd => 'Agregar widget';

  @override
  String get dashwAddTitle => 'Agregar un widget';

  @override
  String dashwAddNamed(String name) {
    return 'Agregar $name';
  }

  @override
  String get dashwPanelClose => 'Cerrar';

  @override
  String get dashwPanelResize => 'Cambiar tamaño del panel';

  @override
  String get dashwKindQuickAdd => 'Agregar rápido';

  @override
  String get dashwKindRoutine => 'Rutina';

  @override
  String get dashwKindTasks => 'Tareas que vencen';

  @override
  String get dashwKindRituals => 'Rituales diarios';

  @override
  String get dashwKindNumber => 'Número';

  @override
  String get dashwKindProgress => 'Progreso';

  @override
  String get dashwKindCountdown => 'Cuenta regresiva';

  @override
  String get dashwKindNote => 'Nota';

  @override
  String get dashwKindUrl => 'Enlace';

  @override
  String get dashwKindFocus => 'Enfoque de hoy';

  @override
  String get dashwDescQuickAdd => 'Un campo que agrega una tarea para hoy.';

  @override
  String get dashwDescRoutine =>
      'Los elementos de la rutina de hoy con sus marcas.';

  @override
  String get dashwDescTasks =>
      'Tareas atrasadas, tareas que vencen hoy y tareas repetitivas.';

  @override
  String get dashwDescRituals =>
      'Enlaces a los rituales de la mañana, de la noche y semanal.';

  @override
  String get dashwDescNumber =>
      'Una cifra: abiertas, atrasadas, que vencen hoy o hechas hoy.';

  @override
  String get dashwDescProgress =>
      'Cuánto del trabajo de hoy está hecho, como barra o como anillo.';

  @override
  String get dashwDescCountdown =>
      'Los días que faltan hasta una fecha que elijas.';

  @override
  String get dashwDescNote => 'Una nota corta que se queda en Hoy.';

  @override
  String get dashwDescUrl =>
      'Una tarjeta de enlace que abre una dirección web fuera de la app.';

  @override
  String get dashwDescFocus =>
      'Los minutos de enfoque de hoy hasta ahora, frente a tu meta.';

  @override
  String dashwMoveUp(String name) {
    return 'Subir $name';
  }

  @override
  String dashwMoveDown(String name) {
    return 'Bajar $name';
  }

  @override
  String dashwConfigure(String name) {
    return 'Ajustes de $name';
  }

  @override
  String dashwSizeOf(String name) {
    return 'Tamaño de $name';
  }

  @override
  String get dashwSizeSmall => 'Pequeño';

  @override
  String get dashwSizeMedium => 'Mediano';

  @override
  String get dashwSizeLarge => 'Grande';

  @override
  String get dashwHide => 'Ocultar';

  @override
  String get dashwShow => 'Mostrar';

  @override
  String get dashwRemove => 'Quitar';

  @override
  String dashwHiddenRow(String name) {
    return '$name (oculto)';
  }

  @override
  String get dashwHidden => 'Widget oculto.';

  @override
  String get dashwShown => 'Widget mostrado.';

  @override
  String get dashwMoved => 'Widget movido.';

  @override
  String get dashwResized => 'Tamaño cambiado.';

  @override
  String get dashwSaved => 'Ajustes del widget guardados.';

  @override
  String get dashwAdded => 'Widget agregado.';

  @override
  String get dashwRemoved => 'Widget quitado.';

  @override
  String get dashwWriteFailed =>
      'No se pudo guardar ese cambio. Se restauró lo anterior.';

  @override
  String dashwRemoveTitle(String name) {
    return '¿Quitar $name?';
  }

  @override
  String get dashwRemoveMessage =>
      'El widget sale de Hoy en todos tus dispositivos. Puedes deshacerlo durante unos segundos.';

  @override
  String get dashwRemoveConfirm => 'Quitar widget';

  @override
  String get dashwCancel => 'Cancelar';

  @override
  String get dashwSave => 'Guardar';

  @override
  String get dashwAddConfirm => 'Agregar';

  @override
  String dashwConfigTitle(String name) {
    return 'Ajustes: $name';
  }

  @override
  String dashwConfigAddTitle(String name) {
    return 'Agregar $name';
  }

  @override
  String get dashwFieldTitle => 'Título';

  @override
  String get dashwOptional => 'Opcional';

  @override
  String get dashwFieldSource => 'Contar';

  @override
  String get dashwSourceOpen => 'Tareas abiertas (atrasadas y que vencen hoy)';

  @override
  String get dashwSourceOverdue => 'Tareas atrasadas';

  @override
  String get dashwSourceDue => 'Vencen hoy';

  @override
  String get dashwSourceDone => 'Hechas hoy';

  @override
  String get dashwFieldStyle => 'Estilo';

  @override
  String get dashwStyleBar => 'Barra';

  @override
  String get dashwStyleRing => 'Anillo';

  @override
  String get dashwFieldDate => 'Fecha';

  @override
  String get dashwDateHint => 'Elige una fecha';

  @override
  String get dashwFieldText => 'Texto';

  @override
  String get dashwFieldUrl => 'Dirección web';

  @override
  String get dashwErrTitle => 'Ponle un título a la cuenta regresiva.';

  @override
  String dashwErrTitleLong(int max) {
    return 'Usa un título de $max caracteres o menos.';
  }

  @override
  String get dashwErrDate => 'Elige la fecha hasta la que contar.';

  @override
  String get dashwErrText => 'Escribe algo para la nota.';

  @override
  String dashwErrTextLong(int max) {
    return 'Usa una nota de $max caracteres o menos.';
  }

  @override
  String get dashwErrUrl =>
      'Escribe una dirección web que empiece con http o https.';

  @override
  String get dashwNumberOpen => 'Tareas abiertas';

  @override
  String get dashwNumberOverdue => 'Atrasadas';

  @override
  String get dashwNumberDue => 'Vencen hoy';

  @override
  String get dashwNumberDone => 'Hechas hoy';

  @override
  String dashwNumberSemantics(int count, String caption) {
    return '$count $caption';
  }

  @override
  String get dashwProgressTitle => 'Progreso de hoy';

  @override
  String dashwProgressSummary(int done, int total) {
    return '$done de $total hechas';
  }

  @override
  String dashwProgressSemantics(int percent, String summary) {
    return '$percent por ciento. $summary';
  }

  @override
  String get dashwProgressNone => 'Nada vence hoy.';

  @override
  String get dashwCountdownToday => 'Hoy';

  @override
  String dashwCountdownDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'días restantes',
      one: 'día restante',
    );
    return '$_temp0';
  }

  @override
  String dashwCountdownPast(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'días atrás',
      one: 'día atrás',
    );
    return '$_temp0';
  }

  @override
  String get dashwCountdownUnset =>
      'Elige una fecha en los ajustes del widget.';

  @override
  String get dashwNoteEmpty => 'Escribe una nota en los ajustes del widget.';

  @override
  String get dashwUrlOpen => 'Abrir enlace';

  @override
  String get dashwUrlInvalid =>
      'Esta dirección no se puede abrir. Revisa los ajustes del widget.';

  @override
  String get dashwUrlFailed => 'No se pudo abrir el enlace.';

  @override
  String dashwFocusMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'minutos de enfoque',
      one: 'minuto de enfoque',
    );
    return '$_temp0';
  }

  @override
  String dashwFocusOfGoal(int goal) {
    return 'minutos de una meta de $goal minutos';
  }

  @override
  String get dashwKindSummary => 'Hoy de un vistazo';

  @override
  String get dashwKindSchedule => 'Agenda';

  @override
  String get dashwKindFocusTimer => 'Temporizador de enfoque';

  @override
  String get dashwKindCalendar => 'Mes';

  @override
  String get dashwKindHabits => 'Hábitos';

  @override
  String get dashwKindProjects => 'Proyectos';

  @override
  String get dashwKindMoney => 'Dinero este mes';

  @override
  String get dashwKindLevel => 'Nivel y XP';

  @override
  String get dashwDescSummary =>
      'El número del día, su anillo de progreso y algunos recuentos discretos.';

  @override
  String get dashwDescSchedule =>
      'Las tareas con hora, los bloques planificados y las sesiones de enfoque de hoy, con una línea de ahora.';

  @override
  String get dashwDescFocusTimer =>
      'Inicia o pausa una sesión de enfoque desde Hoy.';

  @override
  String get dashwDescCalendar =>
      'Este mes, con una marca en cada día que tiene algo pendiente.';

  @override
  String get dashwDescHabits =>
      'Los hábitos de hoy, cada uno con sus últimos siete días.';

  @override
  String get dashwDescProjects =>
      'Proyectos activos con cuánto de cada uno está hecho.';

  @override
  String get dashwDescMoney =>
      'Ingresos, gastos, el neto y el presupuesto usado este mes.';

  @override
  String get dashwDescLevel =>
      'Tu nivel y XP, en pequeño y discreto. Solo aparece si lo añades.';

  @override
  String get tdashLayoutLabel => 'Diseño de Hoy';

  @override
  String tdashLayoutButton(String name) {
    return 'Diseño: $name';
  }

  @override
  String get tdashLayoutSimple => 'Sencillo';

  @override
  String get tdashLayoutBalanced => 'Equilibrado';

  @override
  String get tdashLayoutFull => 'Panel completo';

  @override
  String get tdashLayoutCustom => 'Personalizado';

  @override
  String get tdashLayoutSimpleBody =>
      'Solo tareas: el número del día, la entrada rápida y tu lista.';

  @override
  String get tdashLayoutBalancedBody =>
      'Tareas con algunos paneles laterales: agenda, enfoque y hábitos.';

  @override
  String get tdashLayoutFullBody =>
      'Todos los paneles: proyectos, el mes, el dinero y más.';

  @override
  String get tdashLayoutCustomBody =>
      'Tu propia disposición desde Personalizar.';

  @override
  String get tdashLayoutSettingsBody =>
      'Cuánto muestra Hoy. Probar un diseño predefinido conserva tu diseño personalizado.';

  @override
  String tdashLayoutPresetNote(String name) {
    return 'Se muestra el diseño $name. Tu diseño personalizado se conserva.';
  }

  @override
  String get tdashLayoutBackToCustom => 'Volver a Personalizado';

  @override
  String get tdashLayoutFailed =>
      'No se pudo guardar el diseño. No se cambió nada.';

  @override
  String tdashEditPresetNote(String name) {
    return 'Hoy muestra el diseño $name. Lo que ordenes aquí cambia tu diseño Personalizado, y Hoy pasa a usarlo.';
  }

  @override
  String tdashLeadLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tareas pendientes hoy',
      one: 'tarea pendiente hoy',
    );
    return '$_temp0';
  }

  @override
  String get tdashLeadAllDone => 'Todo lo de hoy está hecho';

  @override
  String get tdashLeadClear => 'Nada pendiente hoy';

  @override
  String tdashLeadNext(DateTime time, String title) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Siguiente: $timeString, $title';
  }

  @override
  String tdashLeadSemantics(int count, String caption) {
    return '$count $caption';
  }

  @override
  String tdashRingLabel(int done, int total) {
    return '$done de $total hechas hoy';
  }

  @override
  String get tdashChipsLabel => 'Recuentos de hoy';

  @override
  String tdashChipOverdue(int count) {
    return '$count vencidas';
  }

  @override
  String tdashChipDone(int count) {
    return '$count hechas';
  }

  @override
  String tdashChipFocus(int minutes) {
    return '$minutes min de enfoque';
  }

  @override
  String tdashChipPlanned(int count) {
    return '$count planificadas';
  }

  @override
  String get tdashLeadUnavailable =>
      'Las cifras del día no están disponibles ahora.';

  @override
  String get tdashPanelOpen => 'Abrir';

  @override
  String tdashOpenNamed(String name) {
    return 'Abrir $name';
  }

  @override
  String get tdashScheduleTitle => 'Agenda de hoy';

  @override
  String get tdashScheduleEmpty =>
      'Hoy no hay nada planificado a una hora fija.';

  @override
  String get tdashSchedulePlan => 'Planificar el día';

  @override
  String tdashScheduleDueAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Vence a las $timeString';
  }

  @override
  String tdashScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Ahora, $timeString';
  }

  @override
  String get tdashScheduleDoneWord => 'hecho';

  @override
  String tdashCalendarMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String tdashCalendarWeekday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('EEEEE', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get tdashFocusTitle => 'Enfoque';

  @override
  String get tdashHabitsEmpty => 'Hoy no toca ningún hábito.';

  @override
  String get tdashHabitsNone => 'Añade un hábito para verlo aquí cada día.';

  @override
  String tdashHabitsMore(int count) {
    return '+$count más';
  }

  @override
  String get tdashProjectsEmpty =>
      'Ningún proyecto activo tiene tareas abiertas.';

  @override
  String tdashProjectLine(int done, int total) {
    return '$done de $total';
  }

  @override
  String tdashProjectSemantics(String name, int done, int total, int percent) {
    return '$name: $done de $total tareas hechas, $percent por ciento';
  }

  @override
  String get tdashMoneyIncome => 'Ingresos';

  @override
  String get tdashMoneySpent => 'Gastado';

  @override
  String get tdashMoneyNet => 'Neto';

  @override
  String tdashMoneyBudget(String spent, String budgeted, int percent) {
    return '$spent de $budgeted presupuestados, $percent % usado';
  }

  @override
  String get tdashMoneyNoBudget => 'No hay presupuesto este mes.';

  @override
  String get tdashMoneyEmpty => 'Aún no hay nada registrado este mes.';

  @override
  String tdashLevelSemantics(String level, String xp) {
    return '$level. $xp';
  }

  @override
  String get tdashScheduleFocusStart => 'Enfocar';

  @override
  String tdashScheduleFocusStartLabel(String title) {
    return 'Empezar a enfocarte en $title';
  }

  @override
  String tdashScheduleFocusUntil(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Enfoque hasta las $timeString';
  }

  @override
  String get tdashScheduleFocusPaused => 'Enfoque en pausa';

  @override
  String tdashCalendarGridLabel(String day) {
    return 'Días de este mes. Día elegido: $day';
  }

  @override
  String get tdashCalendarOpenDay =>
      'Abre el día elegido en Calendario. Las flechas eligen otro día.';

  @override
  String get studentTitle => 'Modo estudiante';

  @override
  String get studentLink => 'Modo estudiante';

  @override
  String get studentPaletteCommand => 'Abrir el Modo estudiante';

  @override
  String get studentCancel => 'Cancelar';

  @override
  String get studentSave => 'Guardar';

  @override
  String get studentSaving => 'Guardando';

  @override
  String get studentSaveFailed => 'No se pudo guardar. No se cambió nada.';

  @override
  String get studentOptional => 'Opcional';

  @override
  String get studentNone => 'Ninguno';

  @override
  String get studentSetupTitle => 'El Modo estudiante aún no está configurado';

  @override
  String get studentSetupMessage =>
      'Agrega tus materias para tener tareas escolares, exámenes y tiempo de estudio en un solo lugar, y para ver tu promedio y la calificación proyectada.';

  @override
  String get studentSetupAction => 'Agrega tu primera materia';

  @override
  String get studentStudyLog => 'Registrar tiempo de estudio';

  @override
  String get studentAddSubject => 'Agregar materia';

  @override
  String get studentAddAssignment => 'Agregar trabajo';

  @override
  String get studentAddExam => 'Agregar examen';

  @override
  String get studentGpaTitle => 'Promedio';

  @override
  String get studentGpaCurrent => 'Promedio actual';

  @override
  String get studentGpaNone =>
      'Aún no hay calificaciones. Define la calificación final de una materia para ver tu promedio.';

  @override
  String studentGpaSemantics(String gpa, String max) {
    return 'Promedio actual $gpa de $max';
  }

  @override
  String get studentGpaProjected => 'Promedio proyectado';

  @override
  String get studentCreditsCompleted => 'Créditos completados';

  @override
  String get studentNextExam => 'Próximo examen';

  @override
  String get studentExamToday => 'Hoy';

  @override
  String studentExamInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'en $days días',
      one: 'en 1 día',
    );
    return '$_temp0';
  }

  @override
  String studentExamDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'hace $days días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String get studentTrendTitle => 'Promedio por semestre';

  @override
  String get studentTrendEmpty =>
      'Asigna un semestre y una calificación final a las materias para ver cómo se mueve tu promedio.';

  @override
  String studentTrendValue(String semester, String cumulative) {
    return '$semester (acumulado $cumulative)';
  }

  @override
  String get studentSubjectsTitle => 'Materias';

  @override
  String get studentShowArchived => 'Mostrar archivadas';

  @override
  String get studentSubjectsEmpty => 'No hay materias que mostrar.';

  @override
  String studentCreditsLine(String credits) {
    return '$credits créditos';
  }

  @override
  String get studentArchivedNote => 'Archivada';

  @override
  String studentGradeSemantics(String letter, String percent) {
    return 'Calificación $letter, $percent';
  }

  @override
  String studentUpcomingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabajos próximos',
      one: '1 trabajo próximo',
    );
    return '$_temp0';
  }

  @override
  String get studentNoOverdue => 'Nada atrasado';

  @override
  String studentOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atrasados',
      one: '1 atrasado',
    );
    return '$_temp0';
  }

  @override
  String studentStudiedTotal(String time) {
    return 'Estudiado $time';
  }

  @override
  String get studentEdit => 'Editar';

  @override
  String get studentArchive => 'Archivar';

  @override
  String get studentUnarchive => 'Mostrar de nuevo';

  @override
  String get studentDelete => 'Eliminar';

  @override
  String get studentAssignmentsTitle => 'Trabajos';

  @override
  String get studentFilterAll => 'Todos';

  @override
  String get studentFilterOverdue => 'Atrasados';

  @override
  String get studentFilterUpcoming => 'Próximos';

  @override
  String studentFilterLabel(String name, int count) {
    return '$name $count';
  }

  @override
  String get studentAllSubjects => 'Todas las materias';

  @override
  String get studentFieldSubject => 'Materia';

  @override
  String get studentAssignmentsEmpty =>
      'Aún no hay trabajos. Agrega el primero para ver qué vence.';

  @override
  String get studentAssignmentsNone =>
      'Ningún trabajo coincide con este filtro.';

  @override
  String get studentUnknownSubject => 'Materia desconocida';

  @override
  String studentDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Vence el $dateString';
  }

  @override
  String studentScoreOf(String percent) {
    return 'Nota $percent';
  }

  @override
  String studentWeightOf(String percent) {
    return 'Peso $percent';
  }

  @override
  String get studentCreateTask => 'Crear tarea';

  @override
  String get studentOpenTask => 'Abrir tarea';

  @override
  String get studentStandingDone => 'Hecho';

  @override
  String studentDaysOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días de atraso',
      one: '1 día de atraso',
    );
    return '$_temp0';
  }

  @override
  String get studentDueToday => 'Vence hoy';

  @override
  String studentDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Quedan $days días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String get studentNoDueDate => 'Sin fecha de vencimiento';

  @override
  String get studentExamsTitle => 'Exámenes';

  @override
  String get studentExamsEmpty =>
      'Aún no hay exámenes. Agrega uno para llevar la cuenta regresiva.';

  @override
  String studentExamLine(String subject, String title) {
    return '$subject: $title';
  }

  @override
  String get studentStudyTitle => 'Tiempo de estudio';

  @override
  String get studentStudyEmpty =>
      'Aún no hay tiempo de estudio registrado. Registra una sesión para empezar el mapa de calor.';

  @override
  String studentHeatmapSemantics(int weeks, String time) {
    return 'Mapa de calor de estudio de las últimas $weeks semanas, $time en total';
  }

  @override
  String studentMinutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String studentHoursShort(int hours) {
    return '$hours h';
  }

  @override
  String studentHoursMinutesShort(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get studentTypeHomework => 'Tarea escolar';

  @override
  String get studentTypeQuiz => 'Prueba corta';

  @override
  String get studentTypeExam => 'Examen';

  @override
  String get studentTypeProject => 'Proyecto';

  @override
  String get studentTypeLab => 'Laboratorio';

  @override
  String get studentSubjectNewTitle => 'Nueva materia';

  @override
  String get studentSubjectEditTitle => 'Editar materia';

  @override
  String get studentAssignmentNewTitle => 'Nuevo trabajo';

  @override
  String get studentAssignmentEditTitle => 'Editar trabajo';

  @override
  String get studentExamNewTitle => 'Nuevo examen';

  @override
  String get studentExamEditTitle => 'Editar examen';

  @override
  String get studentFieldName => 'Nombre';

  @override
  String get studentFieldTeacher => 'Profesor';

  @override
  String get studentFieldCredits => 'Créditos';

  @override
  String get studentFieldSemester => 'Semestre';

  @override
  String get studentFieldGrade => 'Calificación final';

  @override
  String get studentFieldTarget => 'Calificación objetivo';

  @override
  String get studentNoGrade => 'Sin calificar';

  @override
  String get studentFieldTitle => 'Título';

  @override
  String get studentFieldType => 'Tipo';

  @override
  String get studentFieldDue => 'Fecha de vencimiento';

  @override
  String get studentFieldWeight => 'Peso, porcentaje del curso';

  @override
  String get studentFieldScore => 'Nota, porcentaje';

  @override
  String get studentFieldExamDate => 'Fecha del examen';

  @override
  String get studentFieldMinutes => 'Minutos estudiados';

  @override
  String get studentFieldStudyDate => 'Fecha';

  @override
  String get studentDateHint => 'Elige una fecha';

  @override
  String get studentNoSubjects => 'Primero agrega una materia.';

  @override
  String get studentChooseSubject => 'Elige una materia';

  @override
  String get studentErrNameRequired => 'Ponle un nombre a la materia.';

  @override
  String studentErrNameLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String get studentErrCredits =>
      'Escribe los créditos como un número con un decimal como máximo, como 3 o 3.5.';

  @override
  String get studentErrSubject => 'Elige una materia.';

  @override
  String get studentErrTitleRequired => 'Ponle un título al trabajo.';

  @override
  String get studentErrWeight => 'Escribe un peso de 0 a 100.';

  @override
  String get studentErrGrade => 'Escribe una nota como número, como 87 u 87.5.';

  @override
  String get studentErrExamDate => 'Elige la fecha del examen.';

  @override
  String get studentErrMinutes => 'Escribe minutos enteros de 1 a 1440.';

  @override
  String get studentErrStudyDate => 'Elige la fecha en que estudiaste.';

  @override
  String get studentWriteFailed =>
      'No se pudo guardar ese cambio. Se restauró lo anterior.';

  @override
  String studentAssignmentDeleted(String title) {
    return '\"$title\" eliminado.';
  }

  @override
  String studentExamDeleted(String name) {
    return 'Se eliminó el examen \"$name\".';
  }

  @override
  String studentSubjectArchived(String name) {
    return '\"$name\" archivada.';
  }

  @override
  String studentSubjectUnarchived(String name) {
    return '\"$name\" volvió.';
  }

  @override
  String studentSubjectDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get studentSubjectDeleteMessage =>
      'Una materia sin trabajos, exámenes ni tiempo de estudio se elimina. Si tiene alguno, se te ofrecerá archivarla.';

  @override
  String get studentSubjectDeleteConfirm => 'Eliminar materia';

  @override
  String studentSubjectBlockedTitle(String name) {
    return '$name tiene trabajo';
  }

  @override
  String get studentSubjectBlockedMessage =>
      'Hay trabajos, exámenes o tiempo de estudio de esta materia, así que no se puede eliminar. Archívala para ocultarla y conservar su historial.';

  @override
  String studentSubjectDeleted(String name) {
    return '\"$name\" eliminada.';
  }

  @override
  String studentStudyLogged(int minutes, String subject) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Se registraron $minutes minutos para $subject.',
      one: 'Se registró 1 minuto para $subject.',
    );
    return '$_temp0';
  }

  @override
  String get fsoundTitle => 'Sonido de enfoque';

  @override
  String get fsoundSubtitle => 'Sonido ambiental para concentrarte mejor.';

  @override
  String get fsoundLink => 'Sonido';

  @override
  String get fsoundPaletteCommand => 'Abrir Sonido de enfoque';

  @override
  String get fsoundUnavailableTitle =>
      'El sonido no está disponible en esta versión';

  @override
  String get fsoundUnavailableBody =>
      'Aún puedes elegir tus sonidos aquí y se recuerdan. Tu temporizador de enfoque funciona como siempre.';

  @override
  String get fsoundProblemTitle => 'No se pudo reproducir el sonido';

  @override
  String get fsoundProblemBody =>
      'Tu temporizador de enfoque no se ve afectado. Inténtalo de nuevo o elige otro sonido.';

  @override
  String get fsoundDismiss => 'Descartar';

  @override
  String get fsoundNowPlaying => 'Sonido';

  @override
  String get fsoundNothing => 'Nada seleccionado';

  @override
  String fsoundMix(String first, String second) {
    return '$first y $second';
  }

  @override
  String get fsoundPlay => 'Reproducir';

  @override
  String get fsoundStop => 'Detener';

  @override
  String get fsoundPlayNothing => 'Primero elige un sonido.';

  @override
  String get fsoundPlayUnavailable =>
      'El sonido no está disponible en esta versión.';

  @override
  String fsoundTimerLeft(String time) {
    return 'Quedan $time en el temporizador de apagado';
  }

  @override
  String get fsoundTimerEnded => 'El temporizador de apagado detuvo el sonido.';

  @override
  String get fsoundVolumeAmbient => 'Volumen ambiental';

  @override
  String get fsoundVolumeBinaural => 'Volumen binaural';

  @override
  String fsoundVolumeValue(int percent) {
    return '$percent por ciento';
  }

  @override
  String get fsoundAmbientTitle => 'Sonidos ambientales';

  @override
  String get fsoundAmbientHint =>
      'Elige un sonido para concentrarte. Elígelo otra vez para apagarlo.';

  @override
  String get fsoundRain => 'Lluvia';

  @override
  String get fsoundCafe => 'Cafetería';

  @override
  String get fsoundForest => 'Bosque';

  @override
  String get fsoundBrown => 'Ruido marrón';

  @override
  String get fsoundWhite => 'Ruido blanco';

  @override
  String get fsoundOcean => 'Océano';

  @override
  String get fsoundBinauralTitle => 'Enfoque binaural (opcional)';

  @override
  String get fsoundBinauralIntro =>
      'Dos tonos ligeramente distintos, uno en cada oído. Es opcional y no es un tratamiento médico.';

  @override
  String get fsoundHeadphones =>
      'Usa audífonos estéreo. Los tonos binaurales no funcionan con altavoces.';

  @override
  String get fsoundBinauralOff => 'Apagado';

  @override
  String get fsoundPresetDeepFocus => 'Enfoque profundo';

  @override
  String get fsoundPresetFlowState => 'Estado de flujo';

  @override
  String get fsoundPresetCalmFocus => 'Enfoque tranquilo';

  @override
  String get fsoundPresetDeepRelax => 'Relajación profunda';

  @override
  String get fsoundPresetDeepSleep => 'Sueño profundo';

  @override
  String get fsoundNoteDeepFocus => 'Ondas beta, 14 Hz. Pensamiento activo.';

  @override
  String get fsoundNoteFlowState => 'Ondas gamma, 40 Hz. Máximo rendimiento.';

  @override
  String get fsoundNoteCalmFocus => 'Ondas alfa, 8 Hz. Enfoque relajado.';

  @override
  String get fsoundNoteDeepRelax => 'Ondas theta, 5 Hz. Meditación.';

  @override
  String get fsoundNoteDeepSleep => 'Ondas delta, 2 Hz. Sueño.';

  @override
  String fsoundPresetLabel(String name, String note) {
    return '$name. $note';
  }

  @override
  String get fsoundTimerTitle =>
      'Temporizador de apagado y valor predeterminado';

  @override
  String get fsoundTimerLabel => 'Detener el sonido después de';

  @override
  String get fsoundTimerOff => 'Apagado';

  @override
  String fsoundTimerMinutes(int minutes) {
    return '$minutes minutos';
  }

  @override
  String get fsoundSaveDefault => 'Guardar como mi predeterminado';

  @override
  String get fsoundUseDefault => 'Usar mi predeterminado';

  @override
  String get fsoundNoDefault => 'Primero guarda un predeterminado.';

  @override
  String get cateditRowTitle => 'Categorías';

  @override
  String get cateditRowBody =>
      'Renombra o combina las categorías de tus tareas';

  @override
  String get cateditKeywords =>
      'categorías categoría etiquetas renombrar combinar prioridades estados';

  @override
  String get cateditTitle => 'Categorías';

  @override
  String get cateditBack => 'Volver a Ajustes';

  @override
  String get cateditListTitle => 'Categorías en uso';

  @override
  String get cateditListBody =>
      'Una categoría es la etiqueta de una tarea. Renombra o combina una aquí y cambian todas las tareas que la tienen.';

  @override
  String get cateditEmpty =>
      'Ninguna tarea tiene categoría todavía. Agrega #trabajo a una tarea en la captura rápida y aparecerá aquí.';

  @override
  String cateditUsage(int total, int open) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total tareas',
      one: '1 tarea',
    );
    return '$_temp0, $open abiertas';
  }

  @override
  String get cateditRename => 'Renombrar';

  @override
  String get cateditRemove => 'Quitar';

  @override
  String get cateditCancel => 'Cancelar';

  @override
  String get cateditSave => 'Guardar';

  @override
  String get cateditNameLabel => 'Nombre';

  @override
  String cateditRenameTitle(String name) {
    return 'Renombrar $name';
  }

  @override
  String cateditRenameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cambian $count tareas.',
      one: 'Cambia 1 tarea.',
    );
    return '$_temp0';
  }

  @override
  String cateditMergeNote(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    return '$name ya existe con $_temp0. Estas tareas se unirán a ella.';
  }

  @override
  String get cateditErrorRequired => 'Ponle un nombre a la categoría.';

  @override
  String cateditErrorTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String cateditRemoveTitle(String name) {
    return '¿Quitar $name?';
  }

  @override
  String cateditRemoveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas tienen esta categoría.',
      one: '1 tarea tiene esta categoría.',
    );
    return '$_temp0 Las tareas se quedan; solo cambia la categoría.';
  }

  @override
  String get cateditMoveTo => 'Mover estas tareas a';

  @override
  String get cateditNoCategory => 'Sin categoría';

  @override
  String get cateditNoCategoryNote =>
      'Las tareas sin categoría y sin proyecto vuelven a la bandeja de entrada.';

  @override
  String get cateditRemoveConfirm => 'Quitar categoría';

  @override
  String get cateditMergeConfirm => 'Mover tareas';

  @override
  String cateditRenamed(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se renombró $from a $to en $count tareas.',
      one: 'Se renombró $from a $to en 1 tarea.',
    );
    return '$_temp0';
  }

  @override
  String cateditRemoved(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se quitó $name de $count tareas.',
      one: 'Se quitó $name de 1 tarea.',
    );
    return '$_temp0';
  }

  @override
  String cateditMerged(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se movieron $count tareas de $from a $to.',
      one: 'Se movió 1 tarea de $from a $to.',
    );
    return '$_temp0';
  }

  @override
  String get cateditWriteFailed =>
      'No se pudo guardar ese cambio. No se cambió nada.';

  @override
  String get cateditFixedTitle => 'Prioridades y estados';

  @override
  String get cateditFixedBody =>
      'Estos vienen integrados y son iguales para todas las tareas.';

  @override
  String get cateditPriorities => 'Prioridades';

  @override
  String get cateditStatuses => 'Estados';

  @override
  String get cateditFixedNote =>
      'Los estados personalizados y renombrar prioridades no forman parte de esta versión.';

  @override
  String get blockerTitle => 'Bloqueador de distracciones';

  @override
  String get blockerSubtitle =>
      'Mantén apps y sitios elegidos fuera de tu camino mientras dura una sesión de enfoque.';

  @override
  String get blockerLink => 'Bloqueador de distracciones';

  @override
  String get blockerCapTitle => 'Qué puede bloquear esta versión';

  @override
  String get blockerCapNone =>
      'Nada. Esta versión no puede bloquear apps ni sitios web.';

  @override
  String get blockerCapNoneBody =>
      'Tu lista se conserva y el bloqueo de enfoque de abajo sigue funcionando. En Android se puede activar el bloqueo de apps; en este dispositivo no se puede bloquear nada.';

  @override
  String get blockerCapAppsOnly =>
      'Las apps que elijas, mientras dura una sesión de enfoque. Los sitios web no se pueden bloquear.';

  @override
  String get blockerCapSitesOnly =>
      'Sitios web de este dispositivo. No se pueden bloquear apps.';

  @override
  String get blockerCapBoth => 'Apps y sitios web de este dispositivo.';

  @override
  String get blockerPermTitle => 'Permisos necesarios';

  @override
  String get blockerPermBody =>
      'El bloqueo no puede empezar hasta que se permitan en los ajustes del sistema.';

  @override
  String get blockerPermUsageAccess => 'Acceso al uso';

  @override
  String get blockerPermUsageAccessWhy =>
      'Permite que TaskFlow vea qué app está abierta.';

  @override
  String get blockerPermAccessibility => 'Accesibilidad';

  @override
  String get blockerPermAccessibilityWhy =>
      'Permite que TaskFlow note una app en el momento en que se abre.';

  @override
  String get blockerPermDrawOverApps => 'Mostrar sobre otras apps';

  @override
  String get blockerPermDrawOverAppsWhy =>
      'Permite a TaskFlow cubrir una app bloqueada con un aviso y un botón para volver.';

  @override
  String blockerPermOpen(String name) {
    return 'Abrir ajustes de $name';
  }

  @override
  String blockerPermOpenFailed(String name) {
    return 'No se pudo abrir la página de ajustes. Abre los ajustes del sistema y busca $name.';
  }

  @override
  String get blockerPermRecheck => 'Comprobar de nuevo';

  @override
  String get blockerStatusTitle => 'Estado';

  @override
  String get blockerSwitchLabel => 'Bloquear durante las sesiones de enfoque';

  @override
  String get blockerSwitchUnavailable =>
      'El bloqueo no está disponible en esta versión.';

  @override
  String get blockerStatusUnavailable =>
      'No bloquea. Esta versión no puede bloquear.';

  @override
  String get blockerStatusOff => 'Desactivado.';

  @override
  String get blockerStatusWaiting =>
      'Activado. El bloqueo empieza con tu próxima sesión de enfoque.';

  @override
  String get blockerStatusNoItems =>
      'Activado, pero la lista aún no tiene nada que bloquear.';

  @override
  String get blockerStatusNeedsPermission =>
      'Activado, pero esperando un permiso.';

  @override
  String get blockerStatusBlocking => 'Bloqueando ahora.';

  @override
  String blockerStatusPaused(String time) {
    return 'En pausa hasta las $time.';
  }

  @override
  String get blockerStatusOnce =>
      'Se dejará pasar el próximo elemento bloqueado.';

  @override
  String get blockerSessionRunning => 'Hay una sesión de enfoque en curso.';

  @override
  String get blockerSessionNone => 'No hay ninguna sesión de enfoque en curso.';

  @override
  String get blockerStrictLabel => 'Modo estricto';

  @override
  String get blockerStrictHelp =>
      'Durante una sesión no se puede cambiar la lista ni pausar el bloqueo. Esto solo bloquea esta pantalla. No te impide cerrar la app ni cambiar los ajustes del sistema.';

  @override
  String get blockerStrictUnavailable =>
      'El modo estricto necesita el bloqueo, que esta versión no puede hacer.';

  @override
  String get blockerStrictLocked =>
      'El modo estricto está activado. La lista está bloqueada hasta que termine la sesión.';

  @override
  String get blockerStrictOffLocked =>
      'El modo estricto no se puede desactivar durante una sesión.';

  @override
  String get blockerLockTitle => 'Bloqueo de enfoque';

  @override
  String get blockerLockBody =>
      'Salir de una sesión de enfoque en curso al volver atrás o cerrar la ventana pregunta primero. Esto funciona en todas las versiones.';

  @override
  String get blockerLockToggle =>
      'Preguntar antes de salir de una sesión de enfoque';

  @override
  String get blockerLockDialogTitle => '¿Salir de tu sesión de enfoque?';

  @override
  String get blockerLockDialogBody =>
      'Todavía hay una sesión en curso. Si sales ahora, rompes tu enfoque.';

  @override
  String get blockerLockStay => 'Quedarme';

  @override
  String get blockerLockLeave => 'Salir de todos modos';

  @override
  String get blockerListTitle => 'Lista de bloqueo';

  @override
  String get blockerListIntro =>
      'Apps y sitios que mantener lejos durante una sesión de enfoque. Un elemento permitido se deja pasar aunque coincida con uno bloqueado.';

  @override
  String get blockerKindApp => 'App';

  @override
  String get blockerKindSite => 'Sitio web';

  @override
  String get blockerModeBlock => 'Bloquear';

  @override
  String get blockerModeAllow => 'Permitir';

  @override
  String get blockerAddLabel => 'App o sitio web';

  @override
  String get blockerAddHintApp =>
      'El nombre de un programa o paquete, como chrome';

  @override
  String get blockerAddHintSite => 'Un sitio, como youtube.com';

  @override
  String get blockerAddButton => 'Agregar';

  @override
  String get blockerAddEmpty => 'Primero escribe una app o un sitio.';

  @override
  String get blockerAddInvalid =>
      'Ese no es un nombre de app ni un sitio válido.';

  @override
  String get blockerAddDuplicate => 'Ese elemento ya está en la lista.';

  @override
  String get blockerListEmpty =>
      'Aún no hay nada en la lista. Agrega una app o un sitio arriba.';

  @override
  String get blockerListAppsHeading => 'Apps';

  @override
  String get blockerListSitesHeading => 'Sitios web';

  @override
  String blockerItemAllowed(String pattern) {
    return '$pattern (permitido)';
  }

  @override
  String blockerItemRemove(String pattern) {
    return 'Quitar $pattern';
  }

  @override
  String get blockerOverrideTitle => 'Dejar pasar algo';

  @override
  String get blockerOverrideBody =>
      'Pausa el bloqueo por un rato corto o deja pasar un elemento bloqueado. Cada uso queda registrado.';

  @override
  String get blockerOverride5 => 'Pausar 5 minutos';

  @override
  String get blockerOverride15 => 'Pausar 15 minutos';

  @override
  String get blockerOverrideOnce => 'Permitir una vez';

  @override
  String get blockerOverrideNeedsBlocking =>
      'Solo disponible mientras se está bloqueando durante una sesión de enfoque.';

  @override
  String get blockerOverrideStrict => 'No disponible en modo estricto.';

  @override
  String get blockerLogTitle => 'Registro de excepciones';

  @override
  String get blockerLogEmpty => 'Aún no hay excepciones.';

  @override
  String blockerLogLine(String when, String choice) {
    return '$when: $choice';
  }

  @override
  String get blockerChoice5 => 'pausado 5 minutos';

  @override
  String get blockerChoice15 => 'pausado 15 minutos';

  @override
  String get blockerChoiceOnce => 'desbloqueado una vez';

  @override
  String get blockerSaveFailed =>
      'No se pudo guardar ese cambio. No se cambió nada.';

  @override
  String get blockerStartFailed =>
      'No se pudo iniciar el bloqueo. Tu sesión de enfoque no se ve afectada.';

  @override
  String get blockerDismiss => 'Descartar';

  @override
  String get voiceMic => 'Hablar';

  @override
  String get voiceTitle => 'Entrada de voz';

  @override
  String get voiceIdleBody =>
      'Di tu tarea en voz alta. Verás el texto y podrás cambiarlo antes de usarlo.';

  @override
  String get voiceStart => 'Iniciar';

  @override
  String get voiceAskingTitle => 'Esperando el permiso del micrófono';

  @override
  String get voiceAskingBody =>
      'Responde la pregunta de tu sistema. No se graba nada hasta que lo permitas.';

  @override
  String get voiceListening => 'Escuchando';

  @override
  String get voiceLevelLabel => 'Nivel de entrada';

  @override
  String voiceElapsed(String time) {
    return '$time hasta ahora';
  }

  @override
  String get voiceHeardSoFar => 'Escuchado hasta ahora';

  @override
  String get voiceStop => 'Detener';

  @override
  String get voiceCancel => 'Cancelar';

  @override
  String get voiceTranscribing => 'Escribiéndolo';

  @override
  String get voiceProgressLabel => 'Progreso';

  @override
  String get voiceReviewTitle => 'Revisa el texto';

  @override
  String get voiceReviewLabel => 'Lo que dijiste';

  @override
  String get voiceReviewHint =>
      'Cambia lo que esté mal. No se guarda nada hasta que agregues la tarea.';

  @override
  String voiceParsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se encontraron $count detalles. Aparecen como fichas cuando uses el texto.',
      one: 'Se encontró 1 detalle. Aparece como ficha cuando uses el texto.',
    );
    return '$_temp0';
  }

  @override
  String get voiceUse => 'Usar este texto';

  @override
  String get voiceUseBlank => 'Primero escribe o di algo.';

  @override
  String get voiceDiscard => 'Descartar';

  @override
  String get voiceAgain => 'Hablar de nuevo';

  @override
  String get voiceNoSpeechTitle => 'No se escuchó nada';

  @override
  String get voiceNoSpeechBody =>
      'No se captó ninguna voz. Revisa el micrófono e inténtalo de nuevo.';

  @override
  String get voiceTryAgain => 'Intentar de nuevo';

  @override
  String get voiceTypeInstead => 'Mejor escribir';

  @override
  String get voiceDeniedTitle => 'El micrófono está desactivado';

  @override
  String get voiceDeniedBody =>
      'TaskFlow no puede escucharte sin el permiso del micrófono.';

  @override
  String get voiceDeniedBlockedBody =>
      'El acceso al micrófono se rechazó de forma definitiva. Actívalo en los ajustes del sistema y vuelve a intentarlo.';

  @override
  String get voiceOpenSettings => 'Abrir ajustes del sistema';

  @override
  String get voiceAskAgain => 'Preguntar de nuevo';

  @override
  String get voiceOpenSettingsFailed =>
      'No se pudo abrir la página de ajustes. Abre los ajustes del sistema y permite el micrófono para TaskFlow.';

  @override
  String get voiceUnavailableTitle => 'La entrada de voz no está disponible';

  @override
  String get voiceUnavailableNotInBuild =>
      'Esta versión de TaskFlow no tiene reconocimiento de voz. Escribir funciona como siempre.';

  @override
  String get voiceUnavailableNoRecognizer =>
      'Este dispositivo no tiene con qué reconocer la voz. Escribir funciona como siempre.';

  @override
  String get voiceUnavailableNoMic =>
      'Este dispositivo no tiene micrófono. Escribir funciona como siempre.';

  @override
  String get voiceUnavailableFailed =>
      'El reconocimiento de voz dejó de funcionar. Escribir funciona como siempre.';

  @override
  String get printSection => 'Imprimir y compartir';

  @override
  String get printIntro =>
      'Documentos para imprimir o enviar. Se crean en este dispositivo con lo que la app tiene ahora mismo.';

  @override
  String get printFontNote =>
      'Los archivos PDF dibujan texto en alfabeto latino, árabe y urdu. El chino, japonés, coreano y otros alfabetos se muestran como ? en un PDF. El texto del standup conserva todos los caracteres.';

  @override
  String get printTasksTitle => 'Lista de tareas (PDF)';

  @override
  String get printTasksBody =>
      'Todas las tareas abiertas, agrupadas por proyecto, con fechas de vencimiento.';

  @override
  String get printWeekTitle => 'Planificador semanal para imprimir (PDF)';

  @override
  String get printWeekBody =>
      'Esta semana, empezando por el lunes: tareas por día y hora, y una franja para tus hábitos. Se imprime en horizontal.';

  @override
  String get printDashboardTitle => 'Panel (PDF)';

  @override
  String get printDashboardBody => 'Las cifras y tareas de hoy en una página.';

  @override
  String get printStandupTitle => 'Standup (texto)';

  @override
  String get printStandupBody =>
      'Lo hecho ayer, lo que haces hoy y los bloqueos, como texto que puedes pegar en un chat.';

  @override
  String get printButtonPdf => 'Guardar PDF';

  @override
  String get printButtonText => 'Guardar archivo de texto';

  @override
  String get printButtonCopy => 'Copiar texto';

  @override
  String get printCopied => 'El standup se copió al portapapeles.';

  @override
  String printScriptWarning(String scripts) {
    return 'Guardado con una limitación: $scripts no se pudo dibujar y se muestra como ? en el PDF.';
  }

  @override
  String get printScriptArabic => 'Texto en árabe y urdu';

  @override
  String get printScriptCjk => 'Texto en chino, japonés y coreano';

  @override
  String get printScriptOther => 'Texto en otros alfabetos';

  @override
  String get printLblTasks => 'Tareas';

  @override
  String get printLblWeek => 'Planificador semanal';

  @override
  String get printLblDashboard => 'Panel';

  @override
  String get printLblStandup => 'Standup';

  @override
  String get printLblGenerated => 'Generado';

  @override
  String get printLblWeekOf => 'Semana del';

  @override
  String get printLblInbox => 'Bandeja de entrada';

  @override
  String get printLblTask => 'Tarea';

  @override
  String get printLblDue => 'Vence';

  @override
  String get printLblPriority => 'Prioridad';

  @override
  String get printLblStatus => 'Estado';

  @override
  String get printLblTime => 'Hora';

  @override
  String get printLblHabits => 'Hábitos';

  @override
  String get printLblNothing => 'Nada';

  @override
  String get printLblOpenTasks => 'Tareas abiertas';

  @override
  String get printLblDueToday => 'Vencen hoy';

  @override
  String get printLblOverdue => 'Atrasadas';

  @override
  String get printLblCompletedToday => 'Completadas hoy';

  @override
  String get printLblFocusMinutes => 'Minutos de enfoque';

  @override
  String get printLblHabitsDone => 'Hábitos hechos';

  @override
  String get printLblToday => 'Hoy';

  @override
  String get printLblDoneYesterday => 'Hecho ayer';

  @override
  String get printLblDoingToday => 'Haciendo hoy';

  @override
  String get printLblBlockers => 'Bloqueos';

  @override
  String get printLblNone => 'Ninguno';

  @override
  String get printLblDoneMark => 'x';

  @override
  String get langHubTitle => 'Idioma y formato numérico';

  @override
  String langHubBody(String language, String numbers) {
    return 'Idioma: $language. Números: $numbers.';
  }

  @override
  String get langKeywords =>
      'idioma lengua traducción inglés urdu chino árabe español formato numérico dígitos cifras arábigo índicos decimal separador language locale number format digits';

  @override
  String get langTitle => 'Idioma de la aplicación';

  @override
  String get langBody =>
      'Elige el idioma en el que se muestra TaskFlow. El cambio se ve al instante.';

  @override
  String get langLabel => 'Idioma de la aplicación';

  @override
  String get langSheetTitle => 'Elige un idioma';

  @override
  String get langEmpty => 'No hay idiomas disponibles.';

  @override
  String get langSystem => 'Seguir el sistema';

  @override
  String langSystemNamed(String language) {
    return 'Seguir el sistema ($language)';
  }

  @override
  String get langNumTitle => 'Formato numérico';

  @override
  String get langNumBody =>
      'Cómo se escriben las cifras en Hoy, en el modo Estudiante y en los importes de dinero.';

  @override
  String get langNumLabel => 'Formato numérico';

  @override
  String get langNumWestern => 'Dígitos occidentales (1.234,56)';

  @override
  String get langNumNative => 'Dígitos arábigo-índicos (١٬٢٣٤٫٥٦)';

  @override
  String get langNumShortWestern => 'Dígitos occidentales';

  @override
  String get langNumShortNative => 'Dígitos arábigo-índicos';

  @override
  String get langNumNote =>
      'Los dígitos arábigo-índicos se aplican en árabe y urdu. Los demás idiomas mantienen los dígitos occidentales.';

  @override
  String get logbookTitle => 'Bitácora';

  @override
  String get logbookIntro =>
      'Las tareas que completaste, de la más reciente a la más antigua, agrupadas por el día en que las terminaste.';

  @override
  String get logbookBack => 'Volver a Tareas';

  @override
  String get logbookToday => 'Hoy';

  @override
  String get logbookYesterday => 'Ayer';

  @override
  String logbookDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '$count tarea',
    );
    return '$_temp0';
  }

  @override
  String logbookDoneAt(String time) {
    return 'Completada a las $time';
  }

  @override
  String logbookDoneAtIn(String time, String project) {
    return 'Completada a las $time en $project';
  }

  @override
  String logbookRowLabel(String title, String detail) {
    return 'Abrir $title. $detail';
  }

  @override
  String get logbookEmptyTitle => 'Aún no has completado nada';

  @override
  String get logbookEmptyBody =>
      'Las tareas que termines aparecerán aquí, la más reciente primero, para que veas lo que lograste.';

  @override
  String get logbookEmptyAction => 'Ir a Tareas';

  @override
  String get logbookLoadMore => 'Mostrar tareas anteriores';

  @override
  String get logbookPaletteCommand => 'Ir a la bitácora';

  @override
  String get dnoteTitle => 'Nota de hoy';

  @override
  String get dnoteLink => 'Nota de hoy';

  @override
  String get dnoteCreatedToast => 'Se creó la nota de hoy.';

  @override
  String get dnoteErrorTitle => 'No se pudo abrir la nota de hoy';

  @override
  String get dnoteError => 'No se cambió nada. Inténtalo de nuevo.';

  @override
  String get dnoteRetry => 'Reintentar';

  @override
  String get dnotePaletteCommand => 'Abrir la nota de hoy';

  @override
  String get sviewTitle => 'Vistas guardadas';

  @override
  String get sviewEmptyTitle => 'Aún no hay vistas guardadas';

  @override
  String get sviewEmptyBody =>
      'Guarda la vista actual, los filtros, el orden y la agrupación con un nombre y recupéralos con un toque. Las vistas se quedan en este dispositivo.';

  @override
  String get sviewSaveCurrent => 'Guardar la vista actual';

  @override
  String get sviewSaveTitle => 'Guardar esta vista';

  @override
  String get sviewSaveBody =>
      'Conserva el modo de vista, los filtros, el orden y la agrupación actuales.';

  @override
  String get sviewNameField => 'Nombre de la vista';

  @override
  String get sviewSaveConfirm => 'Guardar';

  @override
  String get sviewRenameTitle => 'Renombrar vista';

  @override
  String get sviewRenameConfirm => 'Renombrar';

  @override
  String get sviewCancel => 'Cancelar';

  @override
  String get sviewNameRequired => 'Escribe un nombre para la vista.';

  @override
  String sviewNameTooLong(int max) {
    return 'Usa $max caracteres o menos.';
  }

  @override
  String get sviewNameTaken => 'Ya existe una vista con ese nombre.';

  @override
  String sviewFull(int max) {
    return 'Puedes tener hasta $max vistas guardadas. Elimina una para guardar otra.';
  }

  @override
  String sviewSavedToast(String name) {
    return 'Vista «$name» guardada.';
  }

  @override
  String sviewDeletedToast(String name) {
    return 'Vista «$name» eliminada.';
  }

  @override
  String sviewApplyLabel(String name, String summary) {
    return 'Aplicar la vista $name. $summary';
  }

  @override
  String sviewMoreLabel(String name) {
    return 'Acciones de la vista $name';
  }

  @override
  String get sviewRename => 'Renombrar';

  @override
  String get sviewDelete => 'Eliminar';

  @override
  String get sviewProjectGone => 'Proyecto: eliminado';

  @override
  String get sviewTagGone => 'Etiqueta: eliminada';

  @override
  String sviewSummaryText(String text) {
    return 'Texto: $text';
  }

  @override
  String sviewAppliedMissingProject(String name) {
    return 'Se aplicó «$name». Su proyecto ya no existe, así que ese filtro se omitió.';
  }

  @override
  String sviewAppliedMissingTag(String name) {
    return 'Se aplicó «$name». Su etiqueta ya no existe, así que ese filtro se omitió.';
  }

  @override
  String sviewAppliedMissingBoth(String name) {
    return 'Se aplicó «$name». Su proyecto y su etiqueta ya no existen, así que esos filtros se omitieron.';
  }

  @override
  String get sviewLoadErrorTitle =>
      'No se pudieron cargar las vistas guardadas';

  @override
  String get sviewLoadError =>
      'Tus tareas no se ven afectadas. Inténtalo de nuevo.';

  @override
  String get sviewRetry => 'Reintentar';

  @override
  String get sviewPaletteCommand => 'Abrir vistas guardadas';

  @override
  String get schedTitle => 'Agenda';

  @override
  String get schedBack => 'Volver a Tareas';

  @override
  String schedIntro(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los próximos $days días',
      one: 'el próximo día',
    );
    return 'Lo que tus tareas repetidas pondrán en $_temp0.';
  }

  @override
  String get schedEmptyNoRulesTitle => 'Aún no hay tareas repetidas';

  @override
  String get schedEmptyNoRules =>
      'Haz que una tarea se repita y sus próximas fechas aparecerán aquí, día por día.';

  @override
  String get schedEmptyWindowTitle => 'Nada programado';

  @override
  String schedEmptyWindow(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'los próximos $days días',
      one: 'el próximo día',
    );
    return 'Ninguna tarea repetida cae en $_temp0. Las pausadas y las terminadas no aparecen.';
  }

  @override
  String get schedToday => 'Hoy';

  @override
  String get schedTomorrow => 'Mañana';

  @override
  String schedDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '$count tarea',
    );
    return '$_temp0';
  }

  @override
  String get schedPaletteCommand => 'Ir a la agenda';

  @override
  String get heatTitle => 'Mapa de calor del año';

  @override
  String get heatSubtitle =>
      'Tareas terminadas, hábitos marcados o minutos de enfoque, un cuadro por cada día.';

  @override
  String get heatOpen => 'Vista anual';

  @override
  String get heatBack => 'Volver al Calendario';

  @override
  String get heatPaletteCommand => 'Abrir el mapa de calor del año';

  @override
  String get heatYearLabel => 'Año';

  @override
  String get heatPreviousYear => 'Año anterior';

  @override
  String get heatNextYear => 'Año siguiente';

  @override
  String get heatThisYear => 'Este año';

  @override
  String get heatMetricLabel => 'Qué contar';

  @override
  String get heatMetricAll => 'Tareas y hábitos';

  @override
  String get heatMetricTasks => 'Tareas';

  @override
  String get heatMetricHabits => 'Hábitos';

  @override
  String get heatTotal => 'Completado';

  @override
  String get heatCurrentStreak => 'Racha actual';

  @override
  String get heatLongestStreak => 'Racha más larga';

  @override
  String get heatBestDay => 'Mejor día';

  @override
  String get heatActiveDays => 'Días con algo completado';

  @override
  String get heatNone => 'Ninguno todavía';

  @override
  String heatDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '$count día',
    );
    return '$_temp0';
  }

  @override
  String heatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completados',
      one: '$count completado',
    );
    return '$_temp0';
  }

  @override
  String heatBestDayValue(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completados',
      one: '$count completado',
    );
    return '$dateString, $_temp0';
  }

  @override
  String heatDayLabel(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completados',
      one: '$count completado',
      zero: 'nada completado',
    );
    return '$dateString: $_temp0';
  }

  @override
  String heatDayBreakdown(int tasks, int habits) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tareas',
      one: '$tasks tarea',
    );
    String _temp1 = intl.Intl.pluralLogic(
      habits,
      locale: localeName,
      other: '$habits días de hábito',
      one: '$habits día de hábito',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get heatSelectHint =>
      'Elige un día para ver qué se completó. Con el teclado, usa las flechas.';

  @override
  String heatGridLabel(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completados',
      one: '$count completado',
    );
    return 'Mapa de calor del año $year: $_temp0';
  }

  @override
  String heatMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String heatMonthLong(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get heatLegendLess => 'Menos';

  @override
  String get heatLegendMore => 'Más';

  @override
  String get heatShowTable => 'Mostrar como tabla';

  @override
  String get heatShowGrid => 'Mostrar como cuadrícula';

  @override
  String get heatTableCaption => 'Completados por mes';

  @override
  String get heatTableMonth => 'Mes';

  @override
  String get heatTableTasks => 'Tareas';

  @override
  String get heatTableHabits => 'Hábitos';

  @override
  String get heatTableTotal => 'Total';

  @override
  String heatEmptyTitle(String year) {
    return 'Nada completado en $year';
  }

  @override
  String get heatEmptyBody =>
      'Termina una tarea o marca un hábito y su día se rellenará aquí.';

  @override
  String get heatErrorTitle => 'No se pudo cargar el mapa de calor';

  @override
  String get heatErrorBody =>
      'Tus tareas y hábitos están a salvo. Inténtalo de nuevo.';

  @override
  String get heatPeriodLabel => 'Periodo';

  @override
  String get heatPeriodLast12 => 'Últimos 12 meses';

  @override
  String get heatPeriodYear => 'Elegir un año';

  @override
  String heatRangeLabel(DateTime from, DateTime to) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMM(localeName);
    final String fromString = fromDateFormat.format(from);
    final intl.DateFormat toDateFormat = intl.DateFormat.yMMM(localeName);
    final String toString = toDateFormat.format(to);

    return 'De $fromString a $toString';
  }

  @override
  String get heatMetricFocus => 'Minutos de enfoque';

  @override
  String get heatFocusTotal => 'Tiempo de enfoque';

  @override
  String heatMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '$count minuto',
    );
    return '$_temp0';
  }

  @override
  String heatBestDayMinutes(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '$count minuto',
    );
    return '$dateString, $_temp0';
  }

  @override
  String heatFocusDayLabel(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos de enfoque',
      one: '$count minuto de enfoque',
      zero: 'sin tiempo de enfoque',
    );
    return '$dateString: $_temp0';
  }

  @override
  String get heatFocusActiveDays => 'Días con tiempo de enfoque';

  @override
  String heatFocusGridLabel(String period, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '$count minuto',
    );
    return 'Mapa de calor de enfoque $period: $_temp0';
  }

  @override
  String get heatTableCaptionFocus => 'Minutos de enfoque por mes';

  @override
  String get heatEmptyRange => 'Nada completado en los últimos 12 meses';

  @override
  String heatFocusEmptyTitle(String year) {
    return 'Sin tiempo de enfoque en $year';
  }

  @override
  String get heatFocusEmptyRange =>
      'Sin tiempo de enfoque en los últimos 12 meses';

  @override
  String get heatFocusEmptyBody =>
      'Termina una sesión de enfoque y su día se rellenará aquí.';

  @override
  String get stmtTitle => 'Extractos';

  @override
  String get stmtPaletteCommand => 'Abrir los extractos mensuales';

  @override
  String get stmtOpenForAccount => 'Extracto';

  @override
  String get stmtAccountLabel => 'Cuenta';

  @override
  String get stmtThisMonth => 'Este mes';

  @override
  String get stmtOpening => 'Saldo inicial';

  @override
  String get stmtClosing => 'Saldo final';

  @override
  String get stmtMoneyIn => 'Entradas';

  @override
  String get stmtMoneyOut => 'Salidas';

  @override
  String get stmtLinesTitle => 'Movimientos del mes';

  @override
  String get stmtColDate => 'Fecha';

  @override
  String get stmtColDescription => 'Descripción';

  @override
  String get stmtColCategory => 'Categoría';

  @override
  String get stmtColChange => 'Cambio';

  @override
  String get stmtColBalance => 'Saldo';

  @override
  String stmtDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String stmtDateAndCategory(String date, String category) {
    return '$date, $category';
  }

  @override
  String stmtRowLabel(
      String date, String description, String change, String balance) {
    return '$date, $description, cambio $change, saldo $balance';
  }

  @override
  String stmtBalanceRowLabel(String date, String description, String balance) {
    return '$date, $description, saldo $balance';
  }

  @override
  String get stmtUncategorised => 'Sin categoría';

  @override
  String get stmtKindTransfer => 'Transferencia';

  @override
  String get stmtKindContribution => 'Aportación al ahorro';

  @override
  String get stmtKindRepayment => 'Pago de deuda';

  @override
  String get stmtEdited => 'editado';

  @override
  String get stmtReversal => 'reverso';

  @override
  String get stmtByCategory => 'Gastos por categoría';

  @override
  String stmtLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count movimientos anulados o sustituidos no están en este extracto.',
      one: '$count movimiento anulado o sustituido no está en este extracto.',
    );
    return '$_temp0';
  }

  @override
  String get stmtAuditLink => 'Abrir la vista de auditoría';

  @override
  String get stmtEmptyTitle => 'Sin movimientos este mes';

  @override
  String get stmtEmptyBody =>
      'La cuenta no tuvo actividad. El saldo inicial y el final son iguales.';

  @override
  String get stmtNoAccountsTitle => 'Aún no hay cuentas';

  @override
  String get stmtNoAccountsBody =>
      'Añade una cuenta y sus meses aparecerán aquí como extractos.';

  @override
  String get stmtNoAccountsAction => 'Añadir una cuenta';

  @override
  String get stmtErrorTitle => 'El extracto no está disponible';

  @override
  String get stmtErrorBody =>
      'No se pudo leer el libro de cuentas, así que no se muestra ningún saldo. Tus registros no han cambiado.';

  @override
  String get stmtExportPdf => 'Exportar PDF';

  @override
  String get stmtExportCsv => 'Exportar CSV';

  @override
  String get stmtExportSection => 'Extracto mensual';

  @override
  String get stmtExportPdfTitle => 'Extracto mensual (PDF)';

  @override
  String get stmtExportCsvTitle => 'Extracto mensual (CSV)';

  @override
  String stmtExportBody(String account, String month) {
    return '$account, $month. Elige la cuenta y el mes en la pantalla Extractos.';
  }

  @override
  String get stmtExportNoAccount =>
      'Añade una cuenta para imprimir un extracto.';

  @override
  String get stmtExportChange => 'Elegir cuenta y mes';

  @override
  String get stmtPrintTitle => 'Extracto';

  @override
  String get stmtPrintPeriod => 'Periodo';

  @override
  String get stmtBasisLabel => 'Base';

  @override
  String get stmtBasisCurrent => 'Corregido';

  @override
  String get stmtBasisRecorded => 'Según se registró';

  @override
  String get stmtBasisCurrentNote =>
      'Saldos corregidos: se aplica cada corrección y anulación hecha después, así que el saldo final es el saldo de la cuenta a fin de mes visto hoy.';

  @override
  String stmtBasisRecordedNote(String month) {
    return 'Saldos según se registraron al final de $month: las filas introducidas después se omiten y las corregidas o anuladas después se muestran como estaban, marcadas.';
  }

  @override
  String get stmtCorrectedLater => 'corregido después';

  @override
  String get stmtVoidedLater => 'anulado después';

  @override
  String stmtEnteredLater(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count filas de este mes se introdujeron después de que terminara y no están en este extracto.',
      one:
          '$count fila de este mes se introdujo después de que terminara y no está en este extracto.',
    );
    return '$_temp0';
  }

  @override
  String stmtCompareTitle(String month) {
    return 'Frente a $month';
  }

  @override
  String stmtCompareRow(String amount, String previous, String change) {
    return '$amount, frente a $previous ($change)';
  }

  @override
  String get stmtCompareCategories => 'Gasto por categoría en ambos meses';

  @override
  String get stmtPrintBasisCurrent =>
      'Base: corregido. Se aplica cada corrección y anulación posterior.';

  @override
  String get stmtPrintBasisRecorded =>
      'Base: según se registró al final del mes. Las filas introducidas después se omiten; las correcciones y anulaciones posteriores no se aplican y van marcadas.';

  @override
  String get stmtPrintComparison => 'Frente al mes anterior';

  @override
  String get stmtPrintDifference => 'Diferencia';

  @override
  String get fanlTitle => 'Tendencias';

  @override
  String get fanlSubtitle =>
      'Cómo se movió tu dinero con el tiempo. Cada gráfico tiene sus números a un toque.';

  @override
  String get fanlPaletteCommand => 'Abrir las tendencias financieras';

  @override
  String get fanlPeriodLabel => 'Periodo';

  @override
  String fanlPeriodMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '$count mes',
    );
    return '$_temp0';
  }

  @override
  String get fanlPeriodAll => 'Todo el tiempo';

  @override
  String get fanlNoAccountsTitle => 'Aún no hay cuentas';

  @override
  String get fanlNoAccountsBody =>
      'Añade una cuenta y algunos movimientos para ver cómo se mueve tu dinero.';

  @override
  String get fanlNoAccountsAction => 'Añadir una cuenta';

  @override
  String fanlMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get fanlUncategorised => 'Sin categoría';

  @override
  String get fanlNetWorthTitle => 'Patrimonio neto en el tiempo';

  @override
  String get fanlNetWorthSubtitle => 'Todo lo que tienes, al final de cada mes';

  @override
  String get fanlNeedsNetWorth =>
      'al menos una cuenta y dos meses que comparar';

  @override
  String fanlNetWorthSummary(String first, String firstMonth, String last,
      String lastMonth, String change) {
    return 'El patrimonio neto pasó de $first en $firstMonth a $last en $lastMonth, una variación de $change.';
  }

  @override
  String get fanlCashFlowTitle => 'Ingresos y gastos por mes';

  @override
  String get fanlCashFlowSubtitle => 'Lo que entró y lo que salió cada mes';

  @override
  String get fanlNeedsCashFlow =>
      'al menos un ingreso o un gasto en este periodo';

  @override
  String get fanlLegendIncome => 'Ingresos';

  @override
  String get fanlLegendExpense => 'Gastos';

  @override
  String fanlCashFlowSummary(String income, String expense, String net) {
    return 'Ingresos $income, gastos $expense, neto $net en este periodo.';
  }

  @override
  String fanlCashFlowRow(String income, String expense, String net) {
    return 'Ingresos $income, gastos $expense, neto $net';
  }

  @override
  String get fanlCategoriesTitle => 'Categorías con más gasto';

  @override
  String get fanlCategoriesSubtitle =>
      'Ordenadas por gasto neto en este periodo';

  @override
  String get fanlNeedsCategories => 'al menos un gasto en este periodo';

  @override
  String fanlShare(int percent) {
    return '$percent%';
  }

  @override
  String fanlCategoryValue(String amount, String share) {
    return '$amount ($share)';
  }

  @override
  String fanlCategoriesSummary(String category, String amount, String share) {
    return '$category es la mayor con $amount, el $share de todo el gasto.';
  }

  @override
  String get fanlTrendTitle => 'Gasto por categoría y mes';

  @override
  String get fanlTrendSubtitle => 'Las tres categorías mayores, mes a mes';

  @override
  String get fanlNeedsTrend => 'gasto en al menos dos meses';

  @override
  String fanlTrendSummary(String category, String first, String last) {
    return 'Gasto mensual de las tres categorías mayores, encabezadas por $category, de $first a $last.';
  }

  @override
  String get fanlSavingsTitle => 'Tasa de ahorro';

  @override
  String get fanlSavingsSubtitle =>
      'La parte de los ingresos que te quedó después de gastar';

  @override
  String get fanlNeedsSavings => 'algún ingreso en este periodo';

  @override
  String fanlSavingsSummary(String rate, String income, String expense) {
    return 'Te quedaste con el $rate de tus ingresos en este periodo: $income de entrada, $expense de salida.';
  }

  @override
  String fanlSavingsRow(String rate, String income, String expense) {
    return '$rate ($income de entrada, $expense de salida)';
  }

  @override
  String get fanlSavingsNoIncome => 'Sin ingresos, sin tasa';

  @override
  String get fanlProjectionTitle => 'Este mes hasta hoy';

  @override
  String get fanlProjectionSubtitle =>
      'Hacia dónde va el gasto al ritmo de hasta ahora';

  @override
  String get fanlNeedsProjection =>
      'gasto este mes y al menos dos días transcurridos';

  @override
  String fanlProjectionEstimate(String amount, String month) {
    return 'Unos $amount a final de $month';
  }

  @override
  String fanlProjectionBasis(String spent, String elapsed, String total) {
    return 'Según $spent gastados en $elapsed de $total días, al mismo ritmo cada día. Redondeado, porque unos pocos días de gasto solo sirven de guía.';
  }

  @override
  String fanlProjectionTooEarly(String spent) {
    return 'Llevas $spent gastados. Vuelve después del segundo día para ver una proyección.';
  }

  @override
  String get fanlProjectionRowSpent => 'Gastado hasta hoy';

  @override
  String get fanlProjectionRowDays => 'Días transcurridos';

  @override
  String fanlProjectionRowDaysValue(String elapsed, String total) {
    return '$elapsed de $total';
  }

  @override
  String get fanlProjectionRowEstimate =>
      'Fin de mes a este ritmo (redondeado)';

  @override
  String get fanlPayeesTitle => 'Principales beneficiarios';

  @override
  String get fanlPayeesSubtitle =>
      'A dónde fue el dinero, según la descripción de cada gasto';

  @override
  String get fanlNeedsPayees =>
      'al menos un gasto con descripción en este periodo';

  @override
  String fanlPayeeValue(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagos',
      one: '$count pago',
    );
    return '$amount, $_temp0';
  }

  @override
  String fanlPayeesSummary(String payee, String amount) {
    return '$payee es el mayor, con $amount.';
  }

  @override
  String get fanlPatternTitle => 'Gasto por día de la semana';

  @override
  String get fanlPatternSubtitle =>
      'Gasto medio de cada día de la semana, hasta hoy';

  @override
  String fanlPatternSummary(DateTime weekday, String amount) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);

    return 'El $weekdayString tiene el gasto medio más alto, $amount al día.';
  }

  @override
  String fanlPatternRow(String average, String total, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '$days día',
    );
    return '$average al día, $total en $_temp0';
  }

  @override
  String get fanlCompareTitle => 'Mes contra mes';

  @override
  String get fanlCompareSubtitle =>
      'Gasto de un mes frente al mes anterior, por categoría';

  @override
  String get fanlCompareMonthLabel => 'Mes que comparar';

  @override
  String get fanlNeedsCompare => 'gasto en este mes o en el anterior';

  @override
  String fanlCompareSummary(String after, String spendAfter, String before,
      String spendBefore, String change) {
    return 'El gasto de $after fue $spendAfter, frente a $spendBefore en $before: $change.';
  }

  @override
  String fanlCompareMore(String amount, String percent) {
    return '$amount más ($percent)';
  }

  @override
  String fanlCompareLess(String amount, String percent) {
    return '$amount menos ($percent)';
  }

  @override
  String fanlCompareMoreNoBase(String amount) {
    return '$amount más, sin nada el mes anterior';
  }

  @override
  String get fanlCompareSame => 'lo mismo';

  @override
  String fanlCompareRow(String before, String after) {
    return '$before y luego $after';
  }

  @override
  String fanlCompareNotOver(String month) {
    return '$month aún no ha terminado, así que tiene menos días que el mes anterior.';
  }

  @override
  String fanlDrillButton(String category) {
    return 'Ver movimientos de $category';
  }

  @override
  String get fanlExportCsv => 'Exportar CSV';

  @override
  String get fanlExportTitle => 'Guardar las tendencias como CSV';

  @override
  String get wkstTitle => 'Primer día de la semana';

  @override
  String get wkstBody =>
      'Las semanas y los meses del calendario, el mapa de calor anual y los gráficos por día de la semana empiezan este día.';

  @override
  String wkstLanguage(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Según el idioma ($dayString)';
  }

  @override
  String wkstDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get tourWelcomeTitle => 'Te damos la bienvenida a TaskFlow';

  @override
  String get tourWelcomeBody =>
      'Un vistazo rápido a dónde está cada cosa. Lleva un minuto y puedes parar en cualquier paso.';

  @override
  String get tourNavTitle => 'Todo tiene su sitio';

  @override
  String get tourNavBodyDesktop =>
      'La barra lateral reúne Hoy, Tareas y cada módulo que elegiste. Los módulos que ocultaste en Ajustes no aparecen.';

  @override
  String get tourNavBodyAndroid =>
      'La barra inferior reúne Hoy, Tareas, Calendario y Enfoque. Más abre todo lo demás.';

  @override
  String get tourCaptureTitle => 'Añade lo que sea, rápido';

  @override
  String get tourCaptureBodyDesktop =>
      'Nuevo abre la captura rápida. Escribe una tarea con fecha o etiqueta, como «llamar a Sam mañana #casa». Ctrl+N funciona desde cualquier lugar.';

  @override
  String get tourCaptureBodyAndroid =>
      'El botón de añadir abre la captura rápida. Escribe una tarea con fecha o etiqueta, como «llamar a Sam mañana #casa».';

  @override
  String get tourSearchTitle => 'Busca y salta';

  @override
  String get tourSearchBodyDesktop =>
      'La búsqueda encuentra tareas, notas y pantallas, y ejecuta comandos. Ctrl+K la abre desde cualquier lugar.';

  @override
  String get tourSearchBodyAndroid =>
      'La búsqueda encuentra tareas, notas y pantallas, y ejecuta comandos.';

  @override
  String get tourFocusTitle => 'Céntrate en una cosa';

  @override
  String get tourFocusBody =>
      'Enfoque pone un temporizador para la tarea que tienes delante y guarda un registro de tus sesiones.';

  @override
  String get tourReplayTitle => 'Eso es todo';

  @override
  String get tourReplayBody =>
      'Puedes repetirlo cuando quieras desde Ajustes, Ayuda.';

  @override
  String get tourOfferLabel => 'Oferta de visita guiada';

  @override
  String get tourOfferTitle => '¿Eres nuevo?';

  @override
  String get tourOfferBody =>
      'Haz una visita de un minuto para ver dónde está cada cosa. Puedes parar en cualquier paso.';

  @override
  String get tourOfferStart => 'Hacer la visita';

  @override
  String get tourOfferLater => 'Ahora no';

  @override
  String get tourBubbleLabel => 'Visita guiada';

  @override
  String tourStepCount(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String get tourNotOnScreen =>
      'Esta parte no está en pantalla ahora, así que no se resalta.';

  @override
  String get tourNext => 'Siguiente';

  @override
  String get tourBack => 'Atrás';

  @override
  String get tourDone => 'Listo';

  @override
  String get tourSkip => 'Saltar la visita';

  @override
  String get tourHelpStart => 'Hacer la visita guiada';

  @override
  String get tourPaletteCommand => 'Hacer la visita guiada';

  @override
  String get updChecking => 'Buscando una versión más nueva…';

  @override
  String updUpToDate(String version, String build) {
    return 'Tienes la versión más reciente, $version (compilación $build).';
  }

  @override
  String get updOffline =>
      'No se pudo acceder a la página de versiones. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get updBadData =>
      'La página de versiones respondió, pero no con datos de versión que TaskFlow pueda leer. No se cambió nada.';

  @override
  String updServerError(int status) {
    return 'La página de versiones respondió con un error ($status). Inténtalo más tarde.';
  }

  @override
  String get updNoVersion =>
      'No se pudo leer la versión instalada, así que no se pudo comparar nada.';

  @override
  String updAvailable(String version) {
    return 'TaskFlow $version está disponible';
  }

  @override
  String updPublished(String date) {
    return 'Publicada el $date';
  }

  @override
  String get updNotesTitle => 'Novedades';

  @override
  String get updNoNotes => 'Esta versión no tiene notas.';

  @override
  String get updNoAsset =>
      'Esta versión no tiene archivo para este dispositivo. Consulta la página de la versión.';

  @override
  String updSize(String size) {
    return 'Tamaño de la descarga: $size';
  }

  @override
  String updChecksum(String hash) {
    return 'SHA-256: $hash';
  }

  @override
  String get updHowAndroid =>
      '«Obtener la actualización» abre el archivo en tu navegador. Cuando se descargue, ábrelo y Android preguntará antes de instalar. Compara el SHA-256 de arriba si quieres asegurarte de que es el archivo correcto.';

  @override
  String get updHowDesktop =>
      '«Obtener la actualización» abre el instalador en tu navegador. Ejecútalo cuando se descargue; tus datos se quedan donde están. Compara el SHA-256 de arriba si quieres asegurarte de que es el archivo correcto.';

  @override
  String get updGet => 'Obtener la actualización';

  @override
  String get updOpenPage => 'Abrir la página de la versión';

  @override
  String get updOpenFailed =>
      'No se pudo abrir el navegador. No se descargó nada.';

  @override
  String updLastChecked(String when) {
    return 'Última comprobación: $when';
  }

  @override
  String get updAutoLabel => 'Buscar actualizaciones una vez por semana';

  @override
  String get updPrivacy =>
      'Una comprobación solo descarga un pequeño archivo de versión de la página de versiones. No se envía nada sobre ti, este dispositivo ni tus datos. La comprobación semanal está desactivada salvo que la actives.';

  @override
  String updToast(String version) {
    return 'TaskFlow $version está disponible.';
  }

  @override
  String get updToastAction => 'Ver';

  @override
  String get updPaletteCommand => 'Buscar actualizaciones';

  @override
  String get vmodelTitle => 'Entrada por voz';

  @override
  String get vmodelBack => 'Volver a Ajustes';

  @override
  String get vmodelRowTitle => 'Entrada por voz';

  @override
  String get vmodelRowBody =>
      'Dicta tareas en la captura rápida, reconocidas en este dispositivo';

  @override
  String get vmodelKeywords =>
      'voz habla micrófono dictado hablar modelo descarga sin conexión';

  @override
  String get vmodelUnsupportedTitle => 'No disponible en este dispositivo';

  @override
  String get vmodelUnsupportedBody =>
      'En esta versión, la entrada por voz solo funciona en Android. Escribir funciona como siempre.';

  @override
  String get vmodelSwitchTitle => 'Entrada por voz';

  @override
  String get vmodelSwitchBody =>
      'Desactivada hasta que la actives. Cuando está activada, Hablar en la captura rápida escucha y revisas el texto antes de usarlo.';

  @override
  String get vmodelSwitchLabel => 'Usar la entrada por voz';

  @override
  String get vmodelSaveFailed =>
      'No se pudo guardar el cambio. No se cambió nada.';

  @override
  String get vmodelNeedsModel =>
      'La entrada por voz está activada, pero primero necesita el modelo de voz de abajo.';

  @override
  String get vmodelModelTitle => 'Modelo de voz';

  @override
  String vmodelModelBody(String size) {
    return 'La voz se reconoce en este dispositivo con un modelo de $size. No viene con la app: se descarga una vez, cuando lo pides, desde Hugging Face (o su réplica si no se puede acceder) y se comprueba antes de usarlo.';
  }

  @override
  String get vmodelStatusChecking => 'Buscando el modelo…';

  @override
  String get vmodelStatusMissing => 'No descargado.';

  @override
  String vmodelStatusDownloading(String received, String total) {
    return 'Descargando: $received de $total';
  }

  @override
  String vmodelStatusInstalled(String size) {
    return 'Descargado y comprobado ($size). La entrada por voz funciona sin conexión.';
  }

  @override
  String get vmodelFailedOffline =>
      'La descarga no pudo llegar al servidor del modelo. No se guardó nada. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get vmodelFailedChecksum =>
      'Un archivo descargado no coincidía con lo esperado, así que se descartó. Inténtalo de nuevo.';

  @override
  String get vmodelFailedStorage =>
      'No se pudo guardar el modelo en este dispositivo. Libera espacio e inténtalo de nuevo.';

  @override
  String get vmodelFailedCancelled => 'Descarga cancelada. No se guardó nada.';

  @override
  String get vmodelProgressLabel => 'Progreso de la descarga';

  @override
  String vmodelDownload(String size) {
    return 'Descargar el modelo ($size)';
  }

  @override
  String get vmodelCancel => 'Cancelar la descarga';

  @override
  String get vmodelDelete => 'Eliminar el modelo';

  @override
  String get vmodelConsentTitle => '¿Descargar el modelo de voz?';

  @override
  String get vmodelConsentConfirm => 'Descargar';

  @override
  String get vmodelConsentCancel => 'Ahora no';

  @override
  String get vmodelDeleteTitle => '¿Eliminar el modelo de voz?';

  @override
  String get vmodelDeleteBody =>
      'La entrada por voz deja de funcionar hasta que vuelvas a descargar el modelo. Tus tareas no se ven afectadas.';

  @override
  String get vmodelDeleteConfirm => 'Eliminar';

  @override
  String get vmodelPrivacyTitle => 'Qué pasa con tu voz';

  @override
  String get vmodelPrivacyBody =>
      'El audio se convierte en texto en este dispositivo y luego se descarta. Nunca se guarda ni se envía a ningún sitio, y nunca se graba nada en segundo plano. Solo se conservan las palabras que aceptas, como texto de una tarea.';

  @override
  String get vmodelPanelOff =>
      'La entrada por voz está desactivada. Actívala en Ajustes, Entrada por voz. Escribir funciona como siempre.';

  @override
  String get vmodelPanelNoModel =>
      'La entrada por voz necesita su modelo de voz, que aún no se ha descargado. Escribir funciona como siempre.';

  @override
  String get vmodelPanelOpenSettings => 'Abrir ajustes de voz';

  @override
  String get vmodelPaletteCommand => 'Ajustes de entrada por voz';

  @override
  String get vmodelLanguageTitle => 'Idioma en el que hablas';

  @override
  String get vmodelLanguageBody =>
      'Cada idioma tiene su propio modelo de voz, que se descarga por separado cuando lo pides.';

  @override
  String vmodelLanguageAuto(String language) {
    return 'Igual que la app: $language';
  }

  @override
  String vmodelLanguageAutoFallback(String language) {
    return 'Igual que la app: $language no tiene modelo de voz, así que se usa el inglés';
  }

  @override
  String vmodelLanguageNone(String language) {
    return 'No hay modelo de voz para $language: sherpa-onnx, el motor sin conexión que usa TaskFlow, todavía no publica un modelo continuo para ese idioma. Elige otro idioma para hablar o escribe.';
  }

  @override
  String get vmodelLanguageLocked =>
      'Termina o cancela la descarga antes de elegir otro idioma.';

  @override
  String vmodelUnderstandsOne(String language) {
    return 'Este modelo entiende $language.';
  }

  @override
  String get vmodelUnderstandsMulti =>
      'Este modelo entiende árabe, chino, inglés, indonesio, japonés, ruso, tailandés y vietnamita. Es grande porque los contiene todos.';

  @override
  String vmodelConsentFor(
      String language, String size, String host, String mirror) {
    return 'TaskFlow descargará el modelo de voz de $language, $size, desde $host (o desde $mirror si no se puede acceder). Usa wifi si tus datos son limitados. Después, la voz se reconoce en este dispositivo: el audio nunca sale de él y nunca se guarda. El micrófono solo se pide cuando pulsas Hablar.';
  }

  @override
  String get appblockLimitsTitle =>
      'Lo que el bloqueo de apps puede y no puede hacer';

  @override
  String get appblockLimitsDoes =>
      'Mientras dura una sesión de enfoque, TaskFlow comprueba más o menos cada segundo qué app está abierta. Si está en tu lista, un aviso la cubre con un botón para volver a TaskFlow.';

  @override
  String get appblockLimitsDelay =>
      'Una app bloqueada puede verse un momento antes de que aparezca el aviso.';

  @override
  String get appblockLimitsProcess =>
      'Funciona mientras TaskFlow está en marcha, algo que el temporizador de enfoque mantiene. Si Android cierra TaskFlow, el bloqueo se detiene.';

  @override
  String get appblockLimitsSites =>
      'Los sitios web no se bloquean, en ningún navegador.';

  @override
  String get appblockLimitsEscape =>
      'Es un empujón, no un candado: siempre puedes terminar la sesión, usar una excepción o retirar los permisos en los ajustes del sistema.';

  @override
  String get appblockChoose => 'Elegir apps';

  @override
  String get appblockPickerTitle => 'Elige las apps que bloquear';

  @override
  String get appblockPickerBody =>
      'Las apps que actives se bloquean durante las sesiones de enfoque, y durante tu horario de bloqueo si lo configuras, mientras el bloqueo esté activado.';

  @override
  String get appblockPickerSearch => 'Buscar apps';

  @override
  String get appblockPickerClear => 'Borrar la búsqueda';

  @override
  String get appblockPickerLoading => 'Cargando apps';

  @override
  String get appblockPickerFailed =>
      'No se pudieron listar las apps de este dispositivo. Aún puedes escribir el nombre de un paquete en la lista.';

  @override
  String get appblockPickerNoMatch => 'Ninguna app coincide con esa búsqueda.';

  @override
  String appblockPickerRow(String label, String package) {
    return '$label ($package)';
  }

  @override
  String get appblockPickerDone => 'Listo';

  @override
  String get appblockScreenTitle => 'Bloqueada por ahora';

  @override
  String get appblockScreenBody =>
      'Esta app está en tu lista de bloqueo en este momento. Vuelve a TaskFlow o ábrela desde allí con una excepción.';

  @override
  String get appblockScreenBack => 'Volver a TaskFlow';

  @override
  String get appblockScheduleTitle => 'Bloquear según un horario';

  @override
  String get appblockScheduleBody =>
      'Bloquea también las apps de tu lista en estos días y horas, sin una sesión de enfoque. El bloqueo debe estar activado arriba.';

  @override
  String get appblockScheduleToggle => 'Usar el horario';

  @override
  String get appblockScheduleDays => 'Días';

  @override
  String get appblockScheduleFrom => 'Desde';

  @override
  String get appblockScheduleUntil => 'Hasta';

  @override
  String get appblockScheduleOvernight =>
      'El final es anterior al inicio, así que cada franja sigue después de medianoche hasta el día siguiente.';

  @override
  String get appblockScheduleNoDays => 'Elige al menos un día.';

  @override
  String get appblockScheduleSame =>
      'El inicio y el final son a la misma hora, así que el horario no bloquea nada.';

  @override
  String appblockScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'El horario está activo ahora, hasta las $timeString.';
  }

  @override
  String appblockScheduleNext(String when) {
    return 'Próximo bloqueo programado: $when.';
  }

  @override
  String get appblockScheduleLimit =>
      'El bloqueo programado solo funciona mientras TaskFlow está en ejecución. Fuera de una sesión de enfoque nada lo mantiene activo, así que Android puede cerrarlo, y entonces no se bloquea nada hasta que vuelvas a abrir TaskFlow.';

  @override
  String get appblockScheduleLocked =>
      'El modo estricto bloquea el horario mientras está activo.';
}
