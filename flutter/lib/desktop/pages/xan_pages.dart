import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';

/// XAN1Desk cyberpunk skin.
/// Self-contained pages switched by the BUILD_MODE dart-define. This file only
/// depends on APIs already used by desktop_home_page.dart, so it compiles with
/// the same toolchain as upstream.
class XanTheme {
  static const Color bg = Color(0xFF070B16);
  static const Color panel = Color(0xFF0E1526);
  static const Color panel2 = Color(0xFF121B30);
  static const Color line = Color(0xFF1D2B4D);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color cyanDim = Color(0xFF0A7F92);
  static const Color magenta = Color(0xFFFF2D95);
  static const Color green = Color(0xFF39FF9E);
  static const Color txt = Color(0xFFDCE7FF);
  static const Color txtDim = Color(0xFF7186B3);
  static const String fontMono = 'monospace';
}

/// XAN1Desk builds are enabled only when the target platform is desktop and a
/// XAN_BUILD dart-define is supplied. Default (unset) keeps upstream UI intact.
const bool _kXanDefineSet =
    bool.hasEnvironment('XAN_BUILD') && bool.fromEnvironment('XAN_BUILD');

/// true -> controller (control end), false -> controlled (be-controlled end).
const bool kXanController = _kXanDefineSet &&
    String.fromEnvironment('XAN_MODE', defaultValue: 'controlled') ==
        'controller';
const bool kXanControlled = _kXanDefineSet && !kXanController;

/// XAN1Desk: 让主窗口尺寸精确贴合卡片，去掉卡片外多余留白。
/// 仅设定初始尺寸并居中，不锁死 min/max —— 被控端点开设置页时仍需放大窗口。
final Set<String> _xanFittedWindows = <String>{};

void _fitXanWindow(String modeLabel) {
  final Size size = modeLabel == '控制端'
      ? const Size(486, 348)
      : const Size(486, 448);
  windowManager.setSize(size).then((_) => windowManager.center()).catchError((_) {});
}

class XanScaffold extends StatelessWidget {
  final String modeLabel;
  final bool showSettings;
  final Widget child;

  const XanScaffold({
    Key? key,
    required this.modeLabel,
    required this.child,
    this.showSettings = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 窗口贴合卡片（仅桌面 exe 端；Web 预览工程不含 windowManager 调用）。
    if (_xanFittedWindows.add(modeLabel)) {
      _fitXanWindow(modeLabel);
    }
    return Scaffold(
      backgroundColor: XanTheme.bg,
      body: Center(
        child: Container(
          width: 470,
          constraints: const BoxConstraints(maxWidth: 470),
          decoration: BoxDecoration(
            color: XanTheme.panel,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: XanTheme.cyanDim, width: 1),
            boxShadow: [
              BoxShadow(color: XanTheme.cyan.withOpacity(0.12), blurRadius: 26),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _titleBar(),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 26, 26, 18),
                child: child,
              ),
              _footer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titleBar() {
    return Container(
      height: 40,
      decoration: const BoxDecoration(
        color: XanTheme.panel2,
        border: Border(bottom: BorderSide(color: XanTheme.cyanDim, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          SizedBox(width: 22, height: 22, child: CustomPaint(painter: _XanLogoPainter())),
          const SizedBox(width: 9),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  const TextSpan(
                    text: 'XAN1Desk ',
                    style: TextStyle(
                      color: XanTheme.cyan,
                      fontSize: 13,
                      fontFamily: XanTheme.fontMono,
                    ),
                  ),
                  const TextSpan(
                    text: 'V4.3 ',
                    style: TextStyle(
                      color: XanTheme.txtDim,
                      fontSize: 13,
                      fontFamily: XanTheme.fontMono,
                    ),
                  ),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Container(
                      margin: const EdgeInsets.only(left: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: XanTheme.magenta.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(2),
                        border:
                            Border.all(color: XanTheme.magenta, width: 1),
                      ),
                      child: Text(
                        modeLabel,
                        style: const TextStyle(
                          color: XanTheme.magenta,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          fontFamily: XanTheme.fontMono,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showSettings)
            IconButton(
              tooltip: translate('Settings'),
              icon: const Icon(Icons.settings_outlined,
                  size: 17, color: XanTheme.txtDim),
              onPressed: () => DesktopTabPage.onAddSetting(),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          const SizedBox(width: 14),
          const Icon(Icons.help_outline, size: 17, color: XanTheme.txtDim),
          const SizedBox(width: 14),
          const Icon(Icons.remove, size: 17, color: XanTheme.txtDim),
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Icons.close, size: 17, color: XanTheme.magenta),
            onPressed: () => windowManager.close(),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _footer() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: XanTheme.line, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '欢迎使用 XAN1Desk 远程 V4.3.0.298',
            style: TextStyle(
              color: XanTheme.txtDim,
              fontSize: 11,
              fontFamily: XanTheme.fontMono,
            ),
          ),
          Text(
            'SYS · ONLINE',
            style: TextStyle(
              color: XanTheme.cyanDim,
              fontSize: 10,
              fontFamily: XanTheme.fontMono,
            ),
          ),
        ],
      ),
    );
  }
}

class _XanLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 * 0.92;

    final hex = Path();
    for (int i = 0; i < 6; i++) {
      final a = (math.pi / 180) * (60 * i - 90);
      final x = c.dx + r * math.cos(a);
      final y = c.dy + r * math.sin(a);
      if (i == 0) {
        hex.moveTo(x, y);
      } else {
        hex.lineTo(x, y);
      }
    }
    hex.close();
    canvas.drawPath(
      hex,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = XanTheme.cyan
        ..strokeWidth = 2,
    );

    final d = r * 0.42;
    final xp = Paint()
      ..color = XanTheme.magenta
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(c.dx - d, c.dy - d), Offset(c.dx + d, c.dy + d), xp);
    canvas.drawLine(Offset(c.dx + d, c.dy - d), Offset(c.dx - d, c.dy + d), xp);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Widget _label(String text) => Text(
      text,
      style: const TextStyle(
        color: XanTheme.cyan,
        fontSize: 14,
        letterSpacing: 4,
        fontFamily: XanTheme.fontMono,
      ),
    );

Widget _readField(TextEditingController controller) => Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1120),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: XanTheme.cyanDim, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: true,
              style: const TextStyle(
                color: XanTheme.txt,
                fontSize: 16,
                letterSpacing: 3,
                fontFamily: XanTheme.fontMono,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const Icon(Icons.refresh, size: 18, color: XanTheme.cyan),
        ],
      ),
    );

Widget _neonButton(String text, Color color, VoidCallback onTap) => GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: color, width: 1),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 13,
            letterSpacing: 3,
            fontFamily: XanTheme.fontMono,
          ),
        ),
      ),
    );

Widget _notice(String text) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: XanTheme.cyan.withOpacity(0.05),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: XanTheme.line, width: 1),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: XanTheme.txtDim,
          fontSize: 12,
          fontFamily: XanTheme.fontMono,
        ),
      ),
    );

/// Controlled (be-controlled) end: remote code + one-time password only.
class XanControlledPage extends StatelessWidget {
  const XanControlledPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final model = gFFI.serverModel;
    return XanScaffold(
      modeLabel: '被控端',
      showSettings: true,
      child: ChangeNotifierProvider<ServerModel>.value(
        value: model,
        child: Consumer<ServerModel>(
          builder: (context, m, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _label('远 程 码 · ID'),
              const SizedBox(height: 12),
              _readField(m.serverId),
              const SizedBox(height: 20),
              _label('一次性密码'),
              const SizedBox(height: 12),
              _readField(m.serverPasswd),
              const SizedBox(height: 18),
              _neonButton('复 制 远 程 码', XanTheme.green, () {
                Clipboard.setData(ClipboardData(text: m.serverId.text));
                showToast(translate('Copied'));
              }),
              const SizedBox(height: 16),
              _notice('● 中心端已连接，远程码有效期 1 天。'),
            ],
          ),
        ),
      ),
    );
  }
}

/// Controller (control) end: remote code input + start remote only.
class XanControllerPage extends StatefulWidget {
  const XanControllerPage({Key? key}) : super(key: key);

  @override
  State<XanControllerPage> createState() => _XanControllerPageState();
}

class _XanControllerPageState extends State<XanControllerPage> {
  final _idController = TextEditingController();

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return XanScaffold(
      modeLabel: '控制端',
      showSettings: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _label('远 程 码'),
          const SizedBox(height: 12),
          Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF0A1120),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: XanTheme.cyanDim, width: 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _idController,
                    style: const TextStyle(
                      color: XanTheme.txt,
                      fontSize: 15,
                      fontFamily: XanTheme.fontMono,
                    ),
                    decoration: const InputDecoration(
                      hintText: '输入远程码开始远程',
                      hintStyle: TextStyle(color: XanTheme.txtDim, fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const Icon(Icons.expand_more, size: 18, color: XanTheme.cyan),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _neonButton('开 始 远 程', XanTheme.cyan, () {
                  connect(context, _idController.text);
                }),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 96,
                child: _neonButton('更 多', XanTheme.magenta, () {
                  connect(context, _idController.text);
                }),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _notice('输入远程码开始远程。'),
        ],
      ),
    );
  }
}
