import 'package:material_ui/material_ui.dart';

import '../domain/plant.dart';
import 'garden_store.dart';

const forest = Color(0xFF214E3A);
const leaf = Color(0xFF6E9C53);
const cream = Color(0xFFF6F2E8);
const clay = Color(0xFFC86B4A);

class HuertoApp extends StatefulWidget {
  const HuertoApp({super.key, required this.store});
  final GardenStore store;
  @override
  State<HuertoApp> createState() => _HuertoAppState();
}

class _HuertoAppState extends State<HuertoApp> {
  @override
  void initState() {
    super.initState();
    widget.store.refresh();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Huerto en Calma',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: leaf,
        primary: forest,
        secondary: clay,
        surface: cream,
      ),
      scaffoldBackgroundColor: cream,
      useMaterial3: true,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
      ),
      cardTheme: const CardThemeData(color: Colors.white, elevation: 0),
    ),
    home: LibraryPage(store: widget.store),
  );
}

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key, required this.store});
  final GardenStore store;
  Future<void> _create(BuildContext context) async {
    final plant = await Navigator.push<Plant>(
      context,
      MaterialPageRoute(builder: (_) => const PlantFormPage()),
    );
    if (plant != null) {
      await store.save(plant);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Huerto en Calma'),
      actions: [
        IconButton(
          tooltip: 'Actualizar plantas',
          onPressed: store.busy ? null : store.refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _create(context),
      icon: const Icon(Icons.add),
      label: const Text('Nueva planta'),
    ),
    body: AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        if (store.busy && store.plants.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (store.error != null && store.plants.isEmpty) {
          return _Message(
            icon: Icons.cloud_off,
            title: 'No pudimos abrir tu huerto',
            body: store.error!,
            action: FilledButton(
              onPressed: store.refresh,
              child: const Text('Reintentar'),
            ),
          );
        }
        if (store.plants.isEmpty) {
          return _Message(
            icon: Icons.local_florist_outlined,
            title: 'Tu huerto empieza con una planta',
            body:
                'Registra su ubicación y decide qué cuidados quieres observar.',
            action: FilledButton(
              onPressed: () => _create(context),
              child: const Text('Agregar planta'),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: store.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
            children: [
              const Text(
                'Observa antes de actuar',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: forest,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Rutinas flexibles, comprobaciones y un historial claro.',
              ),
              if (store.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: MaterialBanner(
                    content: Text(store.error!),
                    actions: [
                      TextButton(
                        onPressed: store.refresh,
                        child: const Text('REINTENTAR'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              ...store.plants.map((plant) {
                final due = plant.due(DateTime.now());
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: leaf.withValues(alpha: .18),
                        child: const Icon(Icons.eco, color: forest),
                      ),
                      title: Text(
                        plant.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${plant.location} · ${plant.routines.length} rutinas',
                      ),
                      trailing: _Pill(
                        text: due.isEmpty
                            ? 'En calma'
                            : '${due.length} por revisar',
                        attention: due.isNotEmpty,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PlantDetailPage(store: store, plantId: plant.id),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    ),
  );
}

class PlantDetailPage extends StatelessWidget {
  const PlantDetailPage({
    super.key,
    required this.store,
    required this.plantId,
  });
  final GardenStore store;
  final String plantId;
  Future<void> _editPlant(BuildContext context, Plant plant) async {
    final value = await Navigator.push<Plant>(
      context,
      MaterialPageRoute(builder: (_) => PlantFormPage(initial: plant)),
    );
    if (value != null) {
      await store.save(value);
    }
  }

  Future<void> _editRoutine(
    BuildContext context,
    Plant plant, [
    CareRoutine? routine,
  ]) async {
    final value = await Navigator.push<CareRoutine>(
      context,
      MaterialPageRoute(builder: (_) => RoutineFormPage(initial: routine)),
    );
    if (value != null) {
      await store.save(plant.upsert(value));
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final plant = store.byId(plantId);
      if (plant == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Planta no disponible')),
        );
      }
      final due = plant.due(DateTime.now());
      return Scaffold(
        appBar: AppBar(
          title: Text(plant.name),
          actions: [
            IconButton(
              tooltip: 'Editar planta',
              onPressed: () => _editPlant(context, plant),
              icon: const Icon(Icons.edit_outlined),
            ),
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'delete' && await _confirm(context)) {
                  final ok = await store.remove(plant.id);
                  if (ok && context.mounted) {
                    Navigator.pop(context);
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Eliminar planta')),
              ],
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editRoutine(context, plant),
          icon: const Icon(Icons.add),
          label: const Text('Nueva rutina'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            Text(
              plant.location,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w900,
                color: forest,
              ),
            ),
            Text('Registrada ${_date(plant.plantedAt)}'),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Estado del huerto'),
                          Text(
                            due.isEmpty
                                ? 'En calma'
                                : '${due.length} cuidados por revisar',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _Pill(
                      text: due.isEmpty ? 'Al día' : 'Revisar',
                      attention: due.isNotEmpty,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: plant.routines.isEmpty
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CareSessionPage(store: store, plantId: plant.id),
                      ),
                    ),
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Abrir cuidados'),
            ),
            const SizedBox(height: 24),
            const Text(
              'Rutinas',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (plant.routines.isEmpty)
              const _InlineEmpty(
                text: 'Aún no hay rutinas. Añade solo las que esta planta necesita.',
              )
            else
              ...plant.routines.map(
                (routine) => Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    leading: Semantics(
                      label: 'Activar ${routine.name}',
                      child: Switch(
                        value: routine.enabled,
                        onChanged: store.busy
                            ? null
                            : (_) =>
                                  store.save(plant.toggleRoutine(routine.id)),
                      ),
                    ),
                    title: Text(routine.name),
                    subtitle: Text(
                      '${kindText(routine.kind)} · cada ${routine.intervalDays} días${routine.isDue(DateTime.now()) ? ' · Revisar ahora' : ''}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Editar ${routine.name}',
                      onPressed: () => _editRoutine(context, plant, routine),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            const Text(
              'Historial reciente',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (plant.logs.isEmpty)
              const _InlineEmpty(text: 'Todavía no hay cuidados registrados.')
            else
              ...plant.logs
                  .take(4)
                  .map(
                    (log) => Card(
                      child: ListTile(
                        leading: Icon(
                          log.outcome == CareOutcome.completed
                              ? Icons.check_circle_outline
                              : Icons.pause_circle_outline,
                          color: log.outcome == CareOutcome.completed
                              ? leaf
                              : clay,
                        ),
                        title: Text(
                          '${log.routineName} · ${log.outcome == CareOutcome.completed ? 'Realizado' : 'Omitido'}',
                        ),
                        subtitle: Text(
                          '${_dateTime(log.at)} · ${soilText(log.soilState)}${log.note.isEmpty ? '' : ' · ${log.note}'}',
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      );
    },
  );
}

class PlantFormPage extends StatefulWidget {
  const PlantFormPage({super.key, this.initial});
  final Plant? initial;
  @override
  State<PlantFormPage> createState() => _PlantFormPageState();
}

class _PlantFormPageState extends State<PlantFormPage> {
  final key = GlobalKey<FormState>();
  late final TextEditingController name, location, date;
  @override
  void initState() {
    super.initState();
    final value = widget.initial;
    name = TextEditingController(text: value?.name ?? '');
    location = TextEditingController(text: value?.location ?? '');
    date = TextEditingController(
      text: value?.plantedAt.toIso8601String().split('T').first ?? '',
    );
  }

  @override
  void dispose() {
    name.dispose();
    location.dispose();
    date.dispose();
    super.dispose();
  }

  void save() {
    if (!key.currentState!.validate()) {
      return;
    }
    Navigator.pop(
      context,
      Plant(
        id:
            widget.initial?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.text.trim(),
        location: location.text.trim(),
        plantedAt: DateTime.parse(date.text),
        routines: widget.initial?.routines ?? const [],
        logs: widget.initial?.logs ?? const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.initial == null ? 'Nueva planta' : 'Editar planta'),
    ),
    body: _Form(
      keyValue: key,
      children: [
        TextFormField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Nombre de la planta'),
          validator: _required,
        ),
        TextFormField(
          controller: location,
          decoration: const InputDecoration(labelText: 'Ubicación y luz'),
          validator: _required,
        ),
        TextFormField(
          controller: date,
          decoration: const InputDecoration(
            labelText: 'Fecha de registro',
            hintText: 'AAAA-MM-DD',
          ),
          keyboardType: TextInputType.datetime,
          validator: (value) {
            if (value == null || DateTime.tryParse(value) == null) {
              return 'Usa una fecha válida';
            }
            return null;
          },
        ),
        FilledButton(onPressed: save, child: const Text('Guardar planta')),
      ],
    ),
  );
}

class RoutineFormPage extends StatefulWidget {
  const RoutineFormPage({super.key, this.initial});
  final CareRoutine? initial;
  @override
  State<RoutineFormPage> createState() => _RoutineFormPageState();
}

class _RoutineFormPageState extends State<RoutineFormPage> {
  final key = GlobalKey<FormState>();
  late final TextEditingController name, interval;
  late CareKind kind;
  late bool moisture;
  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.initial?.name ?? '');
    interval = TextEditingController(
      text: widget.initial?.intervalDays.toString() ?? '',
    );
    kind = widget.initial?.kind ?? CareKind.watering;
    moisture = widget.initial?.requiresMoistureCheck ?? true;
  }

  @override
  void dispose() {
    name.dispose();
    interval.dispose();
    super.dispose();
  }

  void save() {
    if (!key.currentState!.validate()) {
      return;
    }
    Navigator.pop(
      context,
      CareRoutine(
        id:
            widget.initial?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.text.trim(),
        kind: kind,
        intervalDays: int.parse(interval.text),
        lastDoneAt: widget.initial?.lastDoneAt,
        enabled: widget.initial?.enabled ?? true,
        requiresMoistureCheck: kind == CareKind.watering && moisture,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.initial == null ? 'Nueva rutina' : 'Editar rutina'),
    ),
    body: _Form(
      keyValue: key,
      children: [
        TextFormField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Nombre de la rutina'),
          validator: _required,
        ),
        DropdownButtonFormField<CareKind>(
          initialValue: kind,
          decoration: const InputDecoration(labelText: 'Tipo de cuidado'),
          items: CareKind.values
              .map(
                (value) => DropdownMenuItem(
                  value: value,
                  child: Text(kindText(value)),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() {
            kind = value!;
            if (kind != CareKind.watering) {
              moisture = false;
            }
          }),
        ),
        TextFormField(
          controller: interval,
          decoration: const InputDecoration(
            labelText: 'Revisar cada (días)',
            helperText: 'Es un recordatorio propio, no una receta universal.',
          ),
          keyboardType: TextInputType.number,
          validator: (value) {
            final parsed = int.tryParse(value ?? '');
            if (parsed == null || parsed < 1 || parsed > 365) {
              return 'Usa un intervalo entre 1 y 365 días';
            }
            return null;
          },
        ),
        if (kind == CareKind.watering)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Comprobar humedad antes de regar'),
            value: moisture,
            onChanged: (value) => setState(() => moisture = value),
          ),
        FilledButton(onPressed: save, child: const Text('Guardar rutina')),
      ],
    ),
  );
}

class CareSessionPage extends StatefulWidget {
  const CareSessionPage({
    super.key,
    required this.store,
    required this.plantId,
  });
  final GardenStore store;
  final String plantId;
  @override
  State<CareSessionPage> createState() => _CareSessionPageState();
}

class _CareSessionPageState extends State<CareSessionPage> {
  String? selected;
  SoilState soil = SoilState.notChecked;
  final note = TextEditingController();
  String? error;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final plant = widget.store.byId(widget.plantId)!;
      final routine = selected == null
          ? null
          : plant.routines.where((item) => item.id == selected).firstOrNull;
      return Scaffold(
        appBar: AppBar(title: const Text('Registrar cuidado')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              '¿Qué observaste?',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: forest,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Elige una rutina y registra lo que realmente necesita la planta.',
            ),
            const SizedBox(height: 18),
            ...plant.routines
                .where((item) => item.enabled)
                .map(
                  (item) => Card(
                    child: Semantics(
                      selected: selected == item.id,
                      button: true,
                      label: 'Seleccionar ${item.name}',
                      child: ListTile(
                        onTap: () => setState(() {
                          selected = item.id;
                          soil = SoilState.notChecked;
                          error = null;
                        }),
                        leading: Icon(
                          selected == item.id
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                        ),
                        title: Text(item.name),
                        subtitle: Text(
                          '${kindText(item.kind)} · cada ${item.intervalDays} días',
                        ),
                      ),
                    ),
                  ),
                ),
            if (routine?.requiresMoistureCheck ?? false) ...[
              const SizedBox(height: 18),
              const Text(
                'Humedad observada',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              ...SoilState.values
                  .where((item) => item != SoilState.notChecked)
                  .map(
                    (value) => Semantics(
                      selected: soil == value,
                      button: true,
                      label: 'Humedad ${soilText(value)}',
                      child: ListTile(
                        onTap: () => setState(() => soil = value),
                        leading: Icon(
                          soil == value
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                        ),
                        title: Text(soilText(value)),
                      ),
                    ),
                  ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: note,
              decoration: const InputDecoration(
                labelText: 'Nota opcional',
                hintText: 'Ej. hojas firmes, sustrato aún húmedo',
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: widget.store.busy
                  ? null
                  : () async {
                      if (routine == null) {
                        setState(() => error = 'Selecciona una rutina');
                        return;
                      }
                      try {
                        final next = plant.recordCare(
                          routineId: routine.id,
                          now: DateTime.now(),
                          soilState: soil,
                          note: note.text,
                        );
                        final skipped =
                            next.logs.first.outcome == CareOutcome.skipped;
                        final ok = await widget.store.save(next);
                        if (ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                skipped
                                    ? 'Humedad registrada; riego omitido'
                                    : 'Cuidado guardado',
                              ),
                            ),
                          );
                          Navigator.pop(context);
                        }
                      } catch (exception) {
                        setState(() => error = exception.toString());
                      }
                    },
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar observación'),
            ),
          ],
        ),
      );
    },
  );
}

class _Form extends StatelessWidget {
  const _Form({required this.keyValue, required this.children});
  final GlobalKey<FormState> keyValue;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Form(
    key: keyValue,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: children
          .expand((item) => [item, const SizedBox(height: 16)])
          .toList(),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
  });
  final IconData icon;
  final String title, body;
  final Widget action;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(icon, size: 56, color: leaf),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          action,
        ],
      ),
    ),
  );
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          const Icon(Icons.inbox_outlined),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.attention});
  final String text;
  final bool attention;
  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(Icons.circle, size: 10, color: attention ? clay : leaf),
    label: Text(text),
  );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Este campo es obligatorio' : null;
String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
String _dateTime(DateTime value) {
  final local = value.toLocal();
  return '${_date(local)} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

Future<bool> _confirm(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Eliminar planta?'),
        content: const Text('También se eliminarán sus rutinas e historial.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    ) ??
    false;
