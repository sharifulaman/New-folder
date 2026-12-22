import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../data/providers.dart';
import '../../platform/app_icon_switcher.dart';
import '../../widgets/widgets.dart';

/// 22 Change app icon: 8 pictures x 7 backgrounds, shown on a pretend home screen.
class AppIconPage extends ConsumerStatefulWidget {
  const AppIconPage({super.key});

  @override
  ConsumerState<AppIconPage> createState() => _AppIconPageState();
}

class _AppIconPageState extends ConsumerState<AppIconPage> {
  late String _picture;
  late String _background;

  @override
  void initState() {
    super.initState();
    final (p, b) = splitIconId(ref.read(settingsStateProvider).appIcon);
    _picture = p;
    _background = b;
  }

  String get _id => '${_picture}_$_background';

  Future<void> _use() async {
    await ref.read(iconSwitcherProvider).setIcon(_id);
    await ref.read(settingsStateProvider.notifier).setAppIcon(_id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Icon changed. On some phones the home screen icon moves to the app list; add it again from there.')));
    }
  }

  Future<void> _photo() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    if (file == null) return;
    final ok = await ref.read(iconSwitcherProvider).pinPhoto(await file.readAsBytes());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(ok ? 'Check your home screen to add the shortcut.' : 'This phone does not allow a photo shortcut.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bangla = ref.watch(settingsStateProvider).bangla;
    final bg = iconBackgrounds[_background]!;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Change app icon', bangla: 'আইকন বদলান'),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              const SizedBox(height: 12),
              // Pretend home screen.
              Container(
                padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(kRadiusScreenCard + 6)),
                child: Column(children: [
                  AppIconTile(picture: _picture, background: bg, size: 108),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(22)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      _homeApp(const _Plain(Color(0xFF2E9E57), Icons.phone_outlined), 'Phone'),
                      _homeApp(const _Plain(Color(0xFF2F74D8), Icons.chat_bubble_outline), 'Messages'),
                      _homeApp(AppIconTile(picture: _picture, background: bg, size: 52), 'Takzo', bold: true),
                      _homeApp(const _Plain(Color(0xFFDB8A00), Icons.calendar_today_outlined), 'Calendar'),
                    ]),
                  ),
                ]),
              ),
              const SectionTitle('Picture', bangla: 'ছবি'),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                childAspectRatio: 0.78,
                children: [
                  for (final p in iconPictures)
                    Semantics(
                      button: true,
                      selected: p.id == _picture,
                      label: p.name,
                      child: GestureDetector(
                        onTap: () => setState(() => _picture = p.id),
                        child: Column(children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: p.id == _picture ? c.text : Colors.transparent, width: 3),
                            ),
                            child: AppIconTile(picture: p.id, background: bg, size: 62),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(fit: BoxFit.scaleDown, child: AppText(bangla ? p.nameBn : p.name, size: TextSizes.small, weight: FontWeight.w600, maxLines: 1)),
                        ]),
                      ),
                    ),
                ],
              ),
              const SectionTitle('Background', bangla: 'পেছনের রঙ'),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (final b in iconBackgrounds.entries)
                  ColourDot(color: b.value, label: b.key, selected: b.key == _background, onTap: () => setState(() => _background = b.key)),
              ]),
              const SizedBox(height: 16),
              Material(
                color: c.raised,
                borderRadius: BorderRadius.circular(kRadiusCard),
                child: InkWell(
                  borderRadius: BorderRadius.circular(kRadiusCard),
                  onTap: _photo,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(kRadiusIconTile)),
                        child: const Icon(Icons.image_outlined, color: kInk),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          TitleWithBangla('My own photo', 'নিজের ছবি', small: true),
                          AppText.small('Adds a home screen shortcut'),
                        ]),
                      ),
                      const Icon(Icons.chevron_right),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PrimaryButton(label: 'Use this icon · ব্যবহার করুন', color: bg == iconBackgrounds['sky'] || bg == iconBackgrounds['mint'] ? kInk : bg, onPressed: _use),
          ),
        ]),
      ),
    );
  }

  Widget _homeApp(Widget icon, String label, {bool bold = false}) => Column(mainAxisSize: MainAxisSize.min, children: [
        icon,
        const SizedBox(height: 6),
        AppText(label, size: TextSizes.smallest, weight: bold ? FontWeight.w700 : FontWeight.w400, color: Colors.white, maxLines: 1),
      ]);
}

class _Plain extends StatelessWidget {
  const _Plain(this.color, this.icon);
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: Colors.white),
      );
}
