import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

/// Every wm_ui component in each of its states. The Light / Dark switch
/// re-themes only this page (not the app) so both can be compared quickly.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  Brightness? _brightness;

  @override
  Widget build(BuildContext context) {
    final b = _brightness ?? Theme.of(context).brightness;
    return Theme(
      data: buildWmTheme(b),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            leading: WmIconButton(
              icon: WmIcons.back,
              semanticLabel: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: const Text('Component gallery'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x32),
            children: [
              SegmentedControl<Brightness>(
                semanticLabel: 'Gallery theme',
                segments: const [
                  WmSegment(value: Brightness.light, label: 'Light'),
                  WmSegment(value: Brightness.dark, label: 'Dark'),
                ],
                selected: b,
                onChanged: (v) => setState(() => _brightness = v),
              ),
              const _Section('Colour tokens', [_Swatches()]),
              const _Section('Type scale', [_TypeScale()]),
              _Section('Buttons', [
                WmButton(label: 'Primary', onPressed: () {}),
                const WmButton(label: 'Primary disabled', onPressed: null),
                WmButton(label: 'Primary loading', loading: true, onPressed: () {}),
                WmButton.secondary(label: 'Secondary', onPressed: () {}),
                const WmButton.secondary(label: 'Secondary disabled', onPressed: null),
                Row(
                  children: [
                    WmButton.text(label: 'Text button', onPressed: () {}),
                    const WmButton.text(label: 'Disabled', onPressed: null),
                  ],
                ),
                Row(
                  children: [
                    WmIconButton(icon: WmIcons.eye, semanticLabel: 'Icon button', onPressed: () {}),
                    WmIconButton(
                      icon: WmIcons.snowflake,
                      semanticLabel: 'Filled icon button',
                      filled: true,
                      onPressed: () {},
                    ),
                    const WmIconButton(icon: WmIcons.bell, semanticLabel: 'Disabled icon button', onPressed: null),
                  ],
                ),
              ]),
              _Section('Wallet buttons', [
                WalletButton(brand: WalletBrand.apple, onPressed: () {}),
                WalletButton(brand: WalletBrand.google, onPressed: () {}),
                const WalletButton(brand: WalletBrand.google, onPressed: null),
              ]),
              const _Section('Amount display', [
                AmountDisplay(currency: 'USD', formatted: '1,240.50'),
                AmountDisplay(currency: 'USD', formatted: '1,111.11'),
                AmountDisplay(currency: 'USD', formatted: '1,240.50', hidden: true),
                AmountDisplay(currency: 'USD', formatted: '100.00', size: AmountSize.heading),
                AmountDisplay(currency: 'USD', formatted: '250.00', size: AmountSize.body, prefix: '+'),
              ]),
              const _Section('Status chips', [
                Wrap(
                  spacing: WmSpace.x8,
                  runSpacing: WmSpace.x8,
                  children: [
                    StatusChip(label: 'Pending', tone: StatusTone.warning),
                    StatusChip(label: 'Paid', tone: StatusTone.success),
                    StatusChip(label: 'Active', tone: StatusTone.success),
                    StatusChip(label: 'Failed', tone: StatusTone.error),
                    StatusChip(label: 'Cancelled', tone: StatusTone.cancelled),
                    StatusChip(label: 'Not in wallet', tone: StatusTone.neutral),
                    StatusChip(label: 'In Google Wallet', tone: StatusTone.success, icon: WmIcons.check),
                  ],
                ),
              ]),
              _Section('Card tile and card art', [
                CardTile(
                  title: 'Wiremit Visa',
                  subtitle: '•••• 4417',
                  trailing: const StatusChip(label: 'Not in wallet', tone: StatusTone.neutral),
                  onTap: () {},
                ),
                const CardTile(
                  title: 'Wiremit Visa',
                  subtitle: '•••• 4417',
                  trailing: StatusChip(label: 'Frozen', tone: StatusTone.warning, icon: WmIcons.snowflake),
                ),
                const CardArt(numberText: '•••• •••• •••• 4417', holderName: 'Rudo Moyo', expiry: '08/29'),
                const CardArt(
                  numberText: '•••• •••• •••• 4417',
                  holderName: 'Rudo Moyo',
                  expiry: '08/29',
                  frozen: true,
                ),
              ]),
              _Section('List rows', [
                ListRow(
                  leading: const WmAvatar(initials: 'TM'),
                  title: 'Tariro M.',
                  subtitle: 'Today, 08:12',
                  trailing: const AmountDisplay(currency: 'USD', formatted: '100.00', size: AmountSize.body),
                  trailingBelow: const StatusChip(label: 'Pending', tone: StatusTone.warning),
                  onTap: () {},
                ),
                const ListRow(
                  leading: WmAvatar(initials: '', icon: WmIcons.phone),
                  title: 'Airtime top-up',
                  subtitle: 'Yesterday, 17:40',
                  trailing: AmountDisplay(currency: 'USD', formatted: '5.00', size: AmountSize.body),
                ),
                const ListRow(title: 'Row with no extras'),
              ]),
              const _Section('Segmented control', [_SegmentedDemo()]),
              const _Section('Code input', [
                _CodeDemo(),
                CodeInput(onChanged: _noop, errorText: "That code didn't match. 2 attempts left."),
                CodeInput(onChanged: _noop, enabled: false),
              ]),
              _Section('Camera frames', [
                const SizedBox(
                  width: 240,
                  child: DocumentFrame(child: ColoredBox(color: Colors.black26)),
                ),
                Row(
                  children: [
                    for (final p in [0.0, 0.4, 1.0])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(WmSpace.x4),
                          child: FaceFrame(
                            progress: p,
                            child: const ColoredBox(color: Colors.black26),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(
                  width: 110,
                  child: FaceFrame(progress: 0.5, failed: true, child: ColoredBox(color: Colors.black26)),
                ),
              ]),
              const _Section('Step indicator', [
                StepIndicator(steps: ['Identity document', 'Liveness', 'Review'], current: 0),
                StepIndicator(steps: ['Identity document', 'Liveness', 'Review'], current: 1),
                StepIndicator(steps: ['Identity document', 'Liveness', 'Review'], current: 2),
              ]),
              const _Section('Checkbox, info note, badges', [
                _CheckboxDemo(),
                InfoNote(text: 'Your photos are encrypted on this phone and deleted once submitted.'),
                Wrap(
                  spacing: WmSpace.x16,
                  runSpacing: WmSpace.x16,
                  children: [
                    ResultBadge(icon: WmIcons.check, tone: StatusTone.success),
                    ResultBadge(icon: WmIcons.face, tone: StatusTone.warning),
                    ResultBadge(icon: WmIcons.lock, tone: StatusTone.error),
                  ],
                ),
              ]),
              _Section('Loading, empty and error', [
                const SkeletonScope(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: 120, height: 14),
                      SizedBox(height: WmSpace.x8),
                      Skeleton(height: 40, radius: WmRadius.card),
                    ],
                  ),
                ),
                const StateView(
                  icon: WmIcons.activity,
                  title: 'No activity yet',
                  message: 'When you send money, it shows up here.',
                ),
                StateView.error(title: "We couldn't load this", message: 'Try again.', onAction: () {}),
              ]),
              const _Section('Icons (24 px, 1.5 px stroke)', [_Icons()]),
            ],
          ),
        ),
      ),
    );
  }
}

void _noop(String _) {}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: WmSpace.x32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: title),
          Divider(color: context.wm.divider),
          for (final w in children)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: WmSpace.x8),
              child: w,
            ),
        ],
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches();

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final entries = {
      'primary': c.primary,
      'primary pressed': c.primaryPressed,
      'background': c.background,
      'surface': c.surface,
      'surface muted': c.surfaceMuted,
      'text primary': c.textPrimary,
      'text secondary': c.textSecondary,
      'border': c.border,
      'success': c.success,
      'warning': c.warning,
      'error': c.error,
    };
    return Wrap(
      spacing: WmSpace.x8,
      runSpacing: WmSpace.x8,
      children: [
        for (final e in entries.entries)
          SizedBox(
            width: 96,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: e.value,
                    borderRadius: WmRadius.inputAll,
                    border: Border.all(color: c.divider),
                  ),
                ),
                const SizedBox(height: WmSpace.x4),
                Text(e.key, style: WmType.caption.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
      ],
    );
  }
}

class _TypeScale extends StatelessWidget {
  const _TypeScale();

  @override
  Widget build(BuildContext context) {
    final t = context.wm.textPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Display 32/40', style: WmType.display.copyWith(color: t)),
        Text('Title 22/28', style: WmType.title.copyWith(color: t)),
        Text('Heading 17/24', style: WmType.heading.copyWith(color: t)),
        Text('Body 15/22', style: WmType.body.copyWith(color: t)),
        Text('Caption 13/18', style: WmType.caption.copyWith(color: t)),
        Text('Button 15/20', style: WmType.button.copyWith(color: t)),
      ],
    );
  }
}

class _SegmentedDemo extends StatefulWidget {
  const _SegmentedDemo();

  @override
  State<_SegmentedDemo> createState() => _SegmentedDemoState();
}

class _SegmentedDemoState extends State<_SegmentedDemo> {
  int _v = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SegmentedControl<int>(
        segments: const [
          WmSegment(value: 0, label: 'Passport'),
          WmSegment(value: 1, label: 'National ID'),
          WmSegment(value: 2, label: 'Licence'),
        ],
        selected: _v,
        onChanged: (v) => setState(() => _v = v),
      ),
      const SizedBox(height: WmSpace.x8),
      const SegmentedControl<int>(
        segments: [
          WmSegment(value: 0, label: 'Disabled'),
          WmSegment(value: 1, label: 'Control'),
        ],
        selected: 0,
        onChanged: null,
      ),
    ],
  );
}

class _CodeDemo extends StatelessWidget {
  const _CodeDemo();

  @override
  Widget build(BuildContext context) => CodeInput(
    onChanged: _noop,
    controller: TextEditingController(text: '481'),
  );
}

class _CheckboxDemo extends StatefulWidget {
  const _CheckboxDemo();

  @override
  State<_CheckboxDemo> createState() => _CheckboxDemoState();
}

class _CheckboxDemoState extends State<_CheckboxDemo> {
  bool _v = false;

  @override
  Widget build(BuildContext context) => WmCheckboxTile(
    value: _v,
    onChanged: (v) => setState(() => _v = v),
    label: 'I agree to the card terms for digital wallets',
  );
}

class _Icons extends StatelessWidget {
  const _Icons();

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Wrap(
      spacing: WmSpace.x16,
      runSpacing: WmSpace.x16,
      children: [
        for (final i in WmIcons.values)
          SizedBox(
            width: 64,
            child: Column(
              children: [
                WmIcon(i),
                const SizedBox(height: WmSpace.x4),
                Text(i.name, style: WmType.caption.copyWith(color: c.textSecondary, fontSize: 11)),
              ],
            ),
          ),
      ],
    );
  }
}
