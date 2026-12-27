import 'package:flutter/widgets.dart';

import 'package:mnd_rider/l10n/l10n.dart';
import 'package:mnd_rider/features/profile/domain/rider_compliance_doc.dart';

/// Localized display name for a compliance document kind.
extension RiderComplianceDocKindL10n on RiderComplianceDocKind {
  String localizedLabel(BuildContext context) => switch (this) {
    RiderComplianceDocKind.license => context.l10n.docKindDrivingLicense,
    RiderComplianceDocKind.insurance => context.l10n.docKindInsurance,
    RiderComplianceDocKind.revenueLicense => context.l10n.docKindRevenueLicense,
  };
}
