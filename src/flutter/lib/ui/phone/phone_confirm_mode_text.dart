import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../phone/phone_channel.dart' show PhoneConfirmMode;
import '../theme/app_icons.dart';

extension PhoneConfirmModeText on PhoneConfirmMode {
  String get label => switch (this) {
    PhoneConfirmMode.ask => appL10n.phoneConfirmAsk,
    PhoneConfirmMode.task => appL10n.phoneConfirmTask,
    PhoneConfirmMode.always => appL10n.phoneConfirmAlways,
    PhoneConfirmMode.byApp => appL10n.phoneConfirmByApp,
    PhoneConfirmMode.silent => appL10n.phoneConfirmSilent,
  };

  String get detail => switch (this) {
    PhoneConfirmMode.ask => appL10n.phoneConfirmAskHint,
    PhoneConfirmMode.task => appL10n.phoneConfirmTaskHint,
    PhoneConfirmMode.always => appL10n.phoneConfirmAlwaysHint,
    PhoneConfirmMode.byApp => appL10n.phoneConfirmByAppHint,
    PhoneConfirmMode.silent => appL10n.phoneConfirmSilentHint,
  };

  IconData get icon => switch (this) {
    PhoneConfirmMode.ask => AppIcons.askFirst,
    PhoneConfirmMode.task => AppIcons.askPerTask,
    PhoneConfirmMode.byApp => AppIcons.appRules,
    PhoneConfirmMode.always || PhoneConfirmMode.silent => AppIcons.noConfirm,
  };
}
