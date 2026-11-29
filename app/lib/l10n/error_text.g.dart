// scripts/strings-to-arb.mjs が作る。手で直さない。
import 'package:typle_core/typle_core.dart';

import 'app_localizations.dart';

/// [error] の `errors.*` の文言を返す。`{name}` は [TypleError.values] で埋める。
/// 知らないキーは `errors.unknown` があればそれ、なければキーそのもの。
String errorText(AppLocalizations l, TypleError error) {
  switch (error.key) {
    case 'workspaceRequestFailed':
      return l.errorsWorkspaceRequestFailed;
    case 'invalidServerData':
      return l.errorsInvalidServerData;
    case 'loginRequired':
      return l.errorsLoginRequired;
    case 'databaseUnavailable':
      return l.errorsDatabaseUnavailable;
    case 'forbiddenRequest':
      return l.errorsForbiddenRequest;
    case 'emptyRequest':
      return l.errorsEmptyRequest;
    case 'workspaceTooLarge':
      return l.errorsWorkspaceTooLarge;
    case 'loginAccountChanged':
      return l.errorsLoginAccountChanged;
    case 'invalidWorkspace':
      return l.errorsInvalidWorkspace;
    case 'conflict':
      return l.errorsConflict;
    case 'workspaceSaveFailed':
      return l.errorsWorkspaceSaveFailed;
    case 'guestReadFailed':
      return l.errorsGuestReadFailed;
    case 'guestQuotaExceeded':
      return l.errorsGuestQuotaExceeded;
    case 'guestWriteFailed':
      return l.errorsGuestWriteFailed;
    case 'loadFailed':
      return l.errorsLoadFailed;
    case 'saveFailed':
      return l.errorsSaveFailed;
    case 'listNameRequired':
      return l.errorsListNameRequired;
    case 'listNameDuplicate':
      return l.errorsListNameDuplicate;
    case 'wordsRequired':
      return l.errorsWordsRequired;
    case 'wordFieldsRequired':
      return l.errorsWordFieldsRequired;
    case 'savedDataUnreadable':
      return l.errorsSavedDataUnreadable;
    case 'savedDataCorrupted':
      return l.errorsSavedDataCorrupted;
    case 'listDeleted':
      return l.errorsListDeleted;
    case 'packFollowed':
      return l.errorsPackFollowed;
    case 'listLimit':
      return l.errorsListLimit(error.values['max'] ?? '');
    case 'importFileType':
      return l.errorsImportFileType;
    case 'importFileEncoding':
      return l.errorsImportFileEncoding;
    case 'importTooLarge':
      return l.errorsImportTooLarge;
    case 'importQuote':
      return l.errorsImportQuote(error.values['line'] ?? '');
    case 'importHeaderRequired':
      return l.errorsImportHeaderRequired;
    case 'importHeaderDuplicate':
      return l.errorsImportHeaderDuplicate;
    case 'importHeaderUnknown':
      return l.errorsImportHeaderUnknown;
    case 'importNoRows':
      return l.errorsImportNoRows;
    case 'importTooManyRows':
      return l.errorsImportTooManyRows;
    case 'importColumnCount':
      return l.errorsImportColumnCount(error.values['line'] ?? '');
    case 'importFieldRequired':
      return l.errorsImportFieldRequired(error.values['line'] ?? '');
    case 'importFieldTooLong':
      return l.errorsImportFieldTooLong(error.values['line'] ?? '');
    case 'deviceDataInvalid':
      return l.errorsDeviceDataInvalid;
    case 'deviceNameRequired':
      return l.errorsDeviceNameRequired;
    case 'deviceNameTooLong':
      return l.errorsDeviceNameTooLong(error.values['max'] ?? '');
    case 'deviceLayoutTooLong':
      return l.errorsDeviceLayoutTooLong(error.values['max'] ?? '');
    case 'deviceDeleted':
      return l.errorsDeviceDeleted;
    case 'deviceNameDuplicate':
      return l.errorsDeviceNameDuplicate(error.values['name'] ?? '');
    case 'deviceLimit':
      return l.errorsDeviceLimit(error.values['max'] ?? '');
    case 'practiceIncomplete':
      return l.errorsPracticeIncomplete;
    case 'recordListDeleted':
      return l.errorsRecordListDeleted;
    case 'localReadFailed':
      return l.errorsLocalReadFailed;
    case 'localWriteFailed':
      return l.errorsLocalWriteFailed;
    case 'writingModelUnavailable':
      return l.errorsWritingModelUnavailable;
    default:
      return error.key;
  }
}
