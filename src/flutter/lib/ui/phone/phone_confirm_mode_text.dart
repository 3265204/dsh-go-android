import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../phone/phone_channel.dart' show PhoneConfirmMode;
import '../theme/app_icons.dart';

extension PhoneConfirmModeText on PhoneConfirmMode {
  String get label => switch (this) {
    PhoneConfirmMode.ask => appL10n.phoneConfirmAsk,
    PhoneConfirmMode.byApp => appL10n.phoneConfirmByApp,
    PhoneConfirmMode.unrestricted => appL10n.phoneConfirmSilent,
  };

  String get detail => switch (this) {
    PhoneConfirmMode.ask => appL10n.phoneConfirmAskHint,
    PhoneConfirmMode.byApp => appL10n.phoneConfirmByAppHint,
    PhoneConfirmMode.unrestricted => appL10n.phoneConfirmSilentHint,
  };

  IconData get icon => switch (this) {
    PhoneConfirmMode.ask => AppIcons.askFirst,
    PhoneConfirmMode.byApp => AppIcons.appRules,
    PhoneConfirmMode.unrestricted => AppIcons.noConfirm,
  };
}
