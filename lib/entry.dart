import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'street.dart';
import 'visits.dart';

class Entry extends StatefulWidget {
  const Entry(this.store, {super.key});
  final Visits store;
  @override
  State<Entry> createState() => _EntryState();
}

class _EntryState extends State<Entry> {
  final shop = TextEditingController(), note = TextEditingController();
  Outcome? selected;
  Uint8List? photo;
  bool saving = false;
  String? error;
  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> capture() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 75,
        requestFullMetadata: false,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 1500000) throw Exception();
      if (mounted) {
        setState(() {
          photo = bytes;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Couldn’t attach photo. Try again or save without one.');
      }
    }
  }

  Future<void> save() async {
    if (saving) return;
    if (shop.text.trim().isEmpty || selected == null) {
      setState(
        () => error = shop.text.trim().isEmpty ? 'Enter a shop name.' : 'Choose an outcome.',
      );
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.store.save(shop.text, selected!, note.text, photo: photo);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Visit wasn’t saved. Check storage and try again.';
        });
      }
    }
  }

  Widget field(String label, TextEditingController controller, String hint, {int lines = 1}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(label),
          TextField(
            controller: controller,
            maxLines: lines,
            textCapitalization: lines == 1
                ? TextCapitalization.words
                : TextCapitalization.sentences,
            textInputAction: lines == 1 ? TextInputAction.done : TextInputAction.newline,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: muted),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Color(0xffced1db)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: blue, width: 1.6),
              ),
            ),
          ),
        ],
      );

  Widget heading(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      label,
      style: const TextStyle(fontSize: 16, color: ink, fontWeight: FontWeight.bold),
    ),
  );

  Widget choice(Outcome outcome) {
    final active = selected == outcome;
    final icon = [
      Icons.shopping_bag_outlined,
      Icons.event_repeat_rounded,
      Icons.remove_circle_outline,
      Icons.storefront_outlined,
    ][outcome.index];
    return Expanded(
      child: Semantics(
        selected: active,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 58),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            backgroundColor: active ? const Color(0xffe8edff) : Colors.white,
            side: BorderSide(
              color: active ? blue : const Color(0xffced1db),
              width: active ? 1.6 : 1,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
          onPressed: () => setState(() {
            selected = outcome;
            error = null;
          }),
          child: Row(
            children: [
              Icon(active ? Icons.check_circle : icon, size: 20, color: active ? blue : muted),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  outcome.label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: active ? blue : ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: paper,
        scrolledUnderElevation: 0,
        leading: const BackButton(),
        title: const Text(
          'Log visit',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24, letterSpacing: -1),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: AbsorbPointer(
              absorbing: saving,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 8),
                      children: [
                        field('Shop name', shop, 'Enter shop name'),
                        const SizedBox(height: 24),
                        heading('Outcome'),
                        Row(
                          children: [
                            choice(Outcome.order),
                            const SizedBox(width: 10),
                            choice(Outcome.followUp),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            choice(Outcome.noOrder),
                            const SizedBox(width: 10),
                            choice(Outcome.closed),
                          ],
                        ),
                        const SizedBox(height: 24),
                        field('Note (optional)', note, 'What happened at this stop?', lines: 3),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (photo != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  photo!,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            Flexible(
                              child: TextButton.icon(
                                onPressed: capture,
                                icon: const Icon(Icons.add_a_photo_outlined),
                                label: Text(
                                  photo == null ? 'Add storefront photo' : 'Retake photo',
                                ),
                              ),
                            ),
                            if (photo != null)
                              IconButton(
                                tooltip: 'Remove photo',
                                onPressed: () => setState(() => photo = null),
                                icon: const Icon(Icons.close),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(error!, style: const TextStyle(color: Color(0xffa13210))),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
                    child: FilledButton(
                      onPressed: save,
                      child: Text(saving ? 'Saving…' : 'Save visit'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
