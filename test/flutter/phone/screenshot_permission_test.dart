import 'package:dsh_app/phone/operator/phone_operator_legacy.dart';
import 'package:dsh_app/phone/operator/phone_operator_loop.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // l10n:keep-begin native screen protocol, including previously saved OCR receipts
  const numbered = [
    '本机文字区域（方括号编号可用于 tap，按当前授权直接调用；V 行只读，文字不证明页面完整或目标可点击）：',
    '本机文字区域（方括号编号可用于 tap，仍走原坐标确认；V 行只读，文字不证明页面完整或目标可点击）：',
  ];
  const readOnly = [
    '本机文字区域（截图像素 720×1600）：V 编号不是 tap 的原生 id；坐标仅供 tap_xy，按当前授权直接调用。文字不证明完整、安全或可点击。',
    '本机文字区域（截图像素 720×1600）：V 编号不是 tap 的原生 id；坐标仅供 tap_xy，仍须原有确认。文字不证明完整、安全或可点击。',
  ];
  test('both screenshot permission formats preserve numbered and read-only OCR without a second read', () async {
    final operator = PhoneOperatorLegacy(call: (name, args) async => fail('Unexpected call to $name'));
    for (final background in [false, true]) {
      for (final header in [...numbered, ...readOnly]) {
        final label = numbered.contains(header) ? '[1] 文字区域 "列表"' : 'V1 "列表"';
        final receipt = [
          '屏幕 ${background ? "b1" : "s1"}，竖屏，键盘收起，共 0 项',
          if (background) '（树扫描完整；已读元素全列出）',
          header,
          label,
        ].join('\n');
        final result = await operator.initial(
          PhoneOperatorToolOutput(receipt),
          PhoneOperatorCancellation(),
          background: background,
        );
        expect(result.outcome, PhoneOperatorOutcome.done);
        expect(result.screen.canVerifyEvidence, isTrue);
        expect(result.screen.evidenceRows, contains(label));
      }
    }
  });
  // l10n:keep-end
}
