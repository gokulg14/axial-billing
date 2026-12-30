// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malayalam (`ml`).
class AppLocalizationsMl extends AppLocalizations {
  AppLocalizationsMl([String locale = 'ml']) : super(locale);

  @override
  String get appName => 'AXIAL';

  @override
  String get appTitle => 'AXIAL ബില്ലിംഗ്';

  @override
  String get login => 'ലോഗിൻ';

  @override
  String get username => 'ഉപയോക്തൃനാമം';

  @override
  String get password => 'പാസ്‌വേഡ്';

  @override
  String get save => 'സേവ് ചെയ്യുക';

  @override
  String get cancel => 'റദ്ദാക്കുക';

  @override
  String get delete => 'ഇല്ലാതാക്കുക';

  @override
  String get edit => 'തിരുത്തുക';

  @override
  String get add => 'ചേർക്കുക';

  @override
  String get search => 'തിരയുക';

  @override
  String get yes => 'അതെ';

  @override
  String get no => 'ഇല്ല';

  @override
  String get dashboard => 'ഡാഷ്ബോർഡ്';

  @override
  String get sales => 'വിൽപ്പന';

  @override
  String get newSale => 'പുതിയ വിൽപ്പന';

  @override
  String get purchases => 'വാങ്ങൽ';

  @override
  String get newPurchase => 'പുതിയ വാങ്ങൽ';

  @override
  String get items => 'ഇനങ്ങൾ';

  @override
  String get parties => 'പാർട്ടികൾ';

  @override
  String get reports => 'റിപ്പോർട്ടുകൾ';

  @override
  String get settings => 'ക്രമീകരണങ്ങൾ';

  @override
  String get users => 'ഉപയോക്താക്കൾ';

  @override
  String get backup => 'ബാക്കപ്പ്';

  @override
  String get ownerTools => 'ഉടമ ടൂളുകൾ';

  @override
  String get today => 'ഇന്ന്';

  @override
  String get thisMonth => 'ഈ മാസം';

  @override
  String get total => 'ആകെ';

  @override
  String get date => 'തീയതി';

  @override
  String get name => 'പേര്';

  @override
  String get phone => 'ഫോൺ';

  @override
  String get address => 'വിലാസം';

  @override
  String get error => 'പിശക്';

  @override
  String get confirm => 'സ്ഥിരീകരിക്കുക';

  @override
  String get language => 'ഭാഷ';

  @override
  String get english => 'English';

  @override
  String get malayalam => 'മലയാളം';

  @override
  String get errInvalidLogin => 'ഉപയോക്തൃനാമമോ പാസ്‌വേഡോ തെറ്റാണ്.';

  @override
  String get errUserDisabled => 'ഈ അക്കൗണ്ട് പ്രവർത്തനരഹിതമാണ്.';

  @override
  String get errNotAllowed => 'ഇത് ചെയ്യാൻ നിങ്ങൾക്ക് അനുമതിയില്ല.';

  @override
  String errRequired(String field) {
    return '$field ആവശ്യമാണ്.';
  }

  @override
  String get errPasswordShort => 'പാസ്‌വേഡിൽ കുറഞ്ഞത് 6 അക്ഷരങ്ങൾ വേണം.';

  @override
  String get errPasswordMismatch => 'പാസ്‌വേഡുകൾ പൊരുത്തപ്പെടുന്നില്ല.';

  @override
  String get errInvalidGstin => 'തിരഞ്ഞെടുത്ത സംസ്ഥാനത്തിന് GSTIN സാധുവല്ല.';

  @override
  String get errInvalidHsn => 'HSN-ൽ 4, 6 അല്ലെങ്കിൽ 8 അക്കങ്ങൾ വേണം.';

  @override
  String errDuplicateBarcode(String item) {
    return 'ഈ barcode ഇതിനകം $item ഉപയോഗിക്കുന്നു.';
  }

  @override
  String errNotEnoughStock(String item) {
    return '$item-ന് ആവശ്യമായ സ്റ്റോക്ക് ഇല്ല.';
  }

  @override
  String get errNoLines => 'കുറഞ്ഞത് ഒരു ഇനമെങ്കിലും ചേർക്കുക.';

  @override
  String get errQtyZero => 'അളവ് പൂജ്യത്തേക്കാൾ കൂടുതലായിരിക്കണം.';

  @override
  String get errDiscountTooHigh => 'ഡിസ്കൗണ്ട് വരി തുകയേക്കാൾ കൂടരുത്.';

  @override
  String get errCompanySetup => 'ആദ്യം കമ്പനി സജ്ജീകരണം പൂർത്തിയാക്കുക.';

  @override
  String get errFutureDate => 'തീയതി ഭാവിയിലായിരിക്കാൻ കഴിയില്ല.';

  @override
  String get errBackdate => 'ഇത്ര പഴയ തീയതി ഉപയോഗിക്കാൻ കഴിയില്ല.';

  @override
  String get errClockWrong =>
      'കമ്പ്യൂട്ടർ തീയതി തെറ്റാണെന്ന് തോന്നുന്നു. പരിശോധിക്കുക.';

  @override
  String get errInvoiceCancelled => 'ഈ രേഖ ഇതിനകം റദ്ദാക്കി.';

  @override
  String errCancelStockSold(String item) {
    return 'റദ്ദാക്കാനാകില്ല: $item-ന്റെ സ്റ്റോക്ക് വിറ്റുകഴിഞ്ഞു.';
  }

  @override
  String errBackupFailed(String reason) {
    return 'ബാക്കപ്പ് പരാജയപ്പെട്ടു: $reason';
  }

  @override
  String get errRestoreInvalid => 'ഇത് സാധുവായ AXIAL ബാക്കപ്പ് ഫയലല്ല.';

  @override
  String get errRestoreNewer =>
      'ഈ ബാക്കപ്പ് ആപ്പിന്റെ പുതിയ പതിപ്പിൽ നിന്നുള്ളതാണ്.';

  @override
  String errPrintFailed(String reason) {
    return 'പ്രിന്റിംഗ് പരാജയപ്പെട്ടു: $reason';
  }

  @override
  String errPrinterMissing(String name) {
    return '$name പ്രിന്റർ കണ്ടെത്തിയില്ല. മറ്റൊരു പ്രിന്റർ തിരഞ്ഞെടുക്കുക.';
  }

  @override
  String get errBarcodeNotFound => 'barcode കണ്ടെത്തിയില്ല.';

  @override
  String get errAlreadyRunning =>
      'AXIAL ഈ കമ്പ്യൂട്ടറിൽ ഇതിനകം പ്രവർത്തിക്കുന്നു.';

  @override
  String get errUnexpected =>
      'എന്തോ പിശക് സംഭവിച്ചു. ഒന്നും സേവ് ചെയ്തില്ല. വീണ്ടും ശ്രമിക്കുക.';

  @override
  String get infoSaved => 'സേവ് ചെയ്തു.';

  @override
  String infoBackupDone(String file) {
    return 'ബാക്കപ്പ് സേവ് ചെയ്തു: $file';
  }

  @override
  String errTooManyLogins(String seconds) {
    return 'ലോഗിൻ ശ്രമങ്ങൾ കൂടുതലായി. $seconds സെക്കൻഡിന് ശേഷം ശ്രമിക്കുക.';
  }

  @override
  String get errInvalidUsername =>
      'ഉപയോക്തൃനാമം 3 മുതൽ 30 വരെ അക്ഷരങ്ങൾ വേണം (a-z, 0-9, ., -, _).';

  @override
  String get errDuplicateUsername => 'ഈ ഉപയോക്തൃനാമം ഇതിനകം ഉപയോഗിക്കുന്നു.';

  @override
  String get errPasswordLong => 'പാസ്‌വേഡ് പരമാവധി 64 അക്ഷരങ്ങളായിരിക്കണം.';

  @override
  String get errInvalidOldPassword => 'നിലവിലെ പാസ്‌വേഡ് തെറ്റാണ്.';

  @override
  String get errCannotDisableSelf =>
      'സ്വന്തം അക്കൗണ്ട് പ്രവർത്തനരഹിതമാക്കാനാകില്ല.';

  @override
  String get errLastAdmin => 'അവസാന സജീവ അഡ്മിനെ നിർത്താനാകില്ല.';

  @override
  String get errNameTooLong => 'പേര് പരമാവധി 100 അക്ഷരങ്ങളായിരിക്കണം.';

  @override
  String get loginSubtitle => 'തുടരാൻ ലോഗിൻ ചെയ്യുക';

  @override
  String get showPassword => 'പാസ്‌വേഡ് കാണിക്കുക';

  @override
  String get hidePassword => 'പാസ്‌വേഡ് മറയ്ക്കുക';

  @override
  String get firstRunTitle => 'പ്രാരംഭ സജ്ജീകരണം';

  @override
  String get firstRunSubtitle =>
      'തുടങ്ങാൻ അഡ്മിനിസ്ട്രേറ്റർ അക്കൗണ്ട് സൃഷ്ടിക്കുക.';

  @override
  String get fullName => 'മുഴുവൻ പേര്';

  @override
  String get confirmPassword => 'പാസ്‌വേഡ് സ്ഥിരീകരിക്കുക';

  @override
  String get createAdmin => 'അഡ്മിൻ അക്കൗണ്ട് സൃഷ്ടിക്കുക';

  @override
  String get changePasswordTitle => 'പാസ്‌വേഡ് മാറ്റുക';

  @override
  String get changePasswordRequired => 'തുടരുന്നതിന് മുമ്പ് പാസ്‌വേഡ് മാറ്റണം.';

  @override
  String get oldPassword => 'നിലവിലെ പാസ്‌വേഡ്';

  @override
  String get newPassword => 'പുതിയ പാസ്‌വേഡ്';

  @override
  String get updatePassword => 'പാസ്‌വേഡ് പുതുക്കുക';

  @override
  String get logout => 'ലോഗൗട്ട്';

  @override
  String get notAllowedTitle => 'അനുമതിയില്ല';

  @override
  String get notAllowedMessage => 'ഈ പേജ് കാണാൻ നിങ്ങൾക്ക് അനുമതിയില്ല.';

  @override
  String get backToDashboard => 'ഡാഷ്ബോർഡിലേക്ക് മടങ്ങുക';

  @override
  String get addUser => 'ഉപയോക്താവിനെ ചേർക്കുക';

  @override
  String get resetPassword => 'പാസ്‌വേഡ് റീസെറ്റ്';

  @override
  String get disableUser => 'നിർത്തുക';

  @override
  String get enableUser => 'സജീവമാക്കുക';

  @override
  String get role => 'റോൾ';

  @override
  String get roleOwner => 'ഉടമ';

  @override
  String get roleAdmin => 'അഡ്മിൻ';

  @override
  String get roleUser => 'ഉപയോക്താവ്';

  @override
  String get status => 'നില';

  @override
  String get active => 'സജീവം';

  @override
  String get inactive => 'നിഷ്ക്രിയം';

  @override
  String get lastLogin => 'അവസാന ലോഗിൻ';

  @override
  String get never => 'ഒരിക്കലുമില്ല';

  @override
  String get actions => 'നടപടികൾ';

  @override
  String get noUsersFound => 'ഉപയോക്താക്കളെ കണ്ടെത്തിയില്ല.';

  @override
  String get userCreated => 'ഉപയോക്താവിനെ ചേർത്തു.';

  @override
  String get passwordResetDone =>
      'പാസ്‌വേഡ് റീസെറ്റ് ചെയ്തു. അടുത്ത ലോഗിനിൽ മാറ്റണം.';

  @override
  String get userEnabled => 'ഉപയോക്താവിനെ സജീവമാക്കി.';

  @override
  String get userDisabled => 'ഉപയോക്താവിനെ നിർത്തി.';

  @override
  String get errInvalidState => 'സാധുവായ ഒരു സംസ്ഥാനം തിരഞ്ഞെടുക്കുക.';

  @override
  String get errLogoTooLarge => 'ലോഗോ ഫയൽ 1 MB അല്ലെങ്കിൽ കുറവായിരിക്കണം.';

  @override
  String get errLogoType => 'ലോഗോ PNG അല്ലെങ്കിൽ JPG ചിത്രമായിരിക്കണം.';

  @override
  String get errDuplicateTaxRate =>
      'ഈ ശതമാനമുള്ള സജീവ നികുതി നിരക്ക് നിലവിലുണ്ട്.';

  @override
  String get errLastTaxRate => 'അവസാന സജീവ നികുതി നിരക്ക് നിർത്താനാകില്ല.';

  @override
  String get errInvalidPrefix =>
      'പ്രിഫിക്സ് 1 മുതൽ 10 അക്ഷരങ്ങൾ വേണം (A-Z, 0-9, അല്ലെങ്കിൽ -).';

  @override
  String get errUnknownSetting => 'അജ്ഞാതമായ ക്രമീകരണ കീ.';

  @override
  String get errInvalidSettingValue => 'ഈ ക്രമീകരണത്തിന് തെറ്റായ മൂല്യം.';

  @override
  String get errInvalidPhone => 'ഫോൺ നമ്പറിൽ 10 മുതൽ 15 അക്കങ്ങൾ വേണം.';

  @override
  String get errInvalidEmail => 'സാധുവായ ഇമെയിൽ വിലാസം നൽകുക.';

  @override
  String errTextTooLong(String field) {
    return '$field പരമാവധി 500 അക്ഷരങ്ങളായിരിക്കണം.';
  }

  @override
  String get settingsTabCompany => 'കമ്പനി';

  @override
  String get settingsTabTaxRates => 'നികുതി നിരക്കുകൾ';

  @override
  String get settingsTabRules => 'നിയമങ്ങൾ';

  @override
  String get settingsTabNumbering => 'നമ്പറിംഗ്';

  @override
  String get settingsTabPrinters => 'പ്രിന്ററുകൾ';

  @override
  String get settingsTabLanguage => 'ഭാഷ';

  @override
  String get companyName => 'കമ്പനി പേര്';

  @override
  String get email => 'ഇമെയിൽ';

  @override
  String get stateLabel => 'സംസ്ഥാനം';

  @override
  String get gstin => 'GSTIN (ഐച്ഛികം)';

  @override
  String get gstinValid => 'സാധുവായ GSTIN';

  @override
  String get gstinInvalidHint =>
      'തിരഞ്ഞെടുത്ത സംസ്ഥാന കോഡിൽ തുടങ്ങുന്ന 15 അക്ഷരങ്ങളാകണം.';

  @override
  String get invoiceFooter => 'ഇൻവോയ്സ് അടിക്കുറിപ്പ്';

  @override
  String get companyLogo => 'കമ്പനി ലോഗോ';

  @override
  String get chooseLogo => 'ലോഗോ തിരഞ്ഞെടുക്കുക';

  @override
  String get clearLogo => 'നീക്കം ചെയ്യുക';

  @override
  String get noLogoSelected => 'ലോഗോ തിരഞ്ഞെടുത്തിട്ടില്ല';

  @override
  String get addTaxRate => 'നികുതി നിരക്ക് ചേർക്കുക';

  @override
  String get editTaxRate => 'നികുതി നിരക്ക് തിരുത്തുക';

  @override
  String get taxRateName => 'നികുതി പേര് (GST % കിട്ടാൻ ഒഴിച്ചിടുക)';

  @override
  String get taxPercent => 'ശതമാനം (%)';

  @override
  String get percent => 'ശതമാനം';

  @override
  String get taxRateAdded => 'നികുതി നിരക്ക് ചേർത്തു.';

  @override
  String get taxRateUpdated => 'നികുതി നിരക്ക് പുതുക്കി.';

  @override
  String get taxRateEnabled => 'നികുതി നിരക്ക് സജീവമാക്കി.';

  @override
  String get taxRateDisabled => 'നികുതി നിരക്ക് നിർത്തി.';

  @override
  String get pricesIncludeTax => 'വിലയിൽ നികുതി ഉൾപ്പെടുന്നു';

  @override
  String get pricesIncludeTaxHelp =>
      'നൽകുന്ന വിൽപ്പന വിലയിൽ GST ഉൾപ്പെട്ടിട്ടുണ്ട്.';

  @override
  String get allowNegativeStock => 'നെഗറ്റീവ് സ്റ്റോക്ക് അനുവദിക്കുക';

  @override
  String get allowNegativeStockHelp =>
      'സ്റ്റോക്ക് പൂജ്യത്തിന് താഴെയായാലും വിൽപ്പന സേവ് ചെയ്യുക.';

  @override
  String get discountMode => 'വരി ഡിസ്കൗണ്ട് രീതി';

  @override
  String get discountModeHelp =>
      'ഓരോ ഇൻവോയ്സ് വരിയിലും ഡിസ്കൗണ്ട് നൽകുന്ന രീതി തിരഞ്ഞെടുക്കുക.';

  @override
  String get discountPercent => 'ശതമാനം (%)';

  @override
  String get discountAmount => 'തുക (രൂപ)';

  @override
  String get roundOff => 'ഇൻവോയ്സ് ആകെ റൗണ്ട് ഓഫ് ചെയ്യുക';

  @override
  String get roundOffHelp =>
      'അവസാന ഇൻവോയ്സ് തുക അടുത്ത രൂപയിലേക്ക് ക്രമീകരിക്കുക.';

  @override
  String get purchaseByUser => 'സ്റ്റാഫിന് (User) വാങ്ങൽ നൽകാൻ അനുമതി';

  @override
  String get purchaseByUserHelp =>
      'User അക്കൗണ്ടുകൾക്ക് പുതിയ വാങ്ങൽ തുറക്കാൻ അനുമതി നൽകുക.';

  @override
  String get receiptWidthMm => 'തെർമൽ രസീത് വീതി';

  @override
  String get receiptWidthHelp =>
      'തെർമൽ രസീതുകൾക്ക് ഉപയോഗിക്കുന്ന പേപ്പർ റോൾ വീതി.';

  @override
  String get receiptWidth58 => '58 mm';

  @override
  String get receiptWidth80 => '80 mm';

  @override
  String get idleLockMinutes => 'നിഷ്ക്രിയ ലോക്ക് മിനിറ്റ് (0 = ഓഫ്)';

  @override
  String get idleLockHelp =>
      'ലോക്ക് ചെയ്യുന്നതിന് മുമ്പുള്ള നിഷ്ക്രിയ സമയം (Phase 2).';

  @override
  String get salesPrefix => 'വിൽപ്പന പ്രിഫിക്സ്';

  @override
  String get purchasePrefix => 'വാങ്ങൽ പ്രിഫിക്സ്';

  @override
  String get salesNumberPreview => 'അടുത്ത വിൽപ്പന നമ്പർ';

  @override
  String get purchaseNumberPreview => 'അടുത്ത വാങ്ങൽ നമ്പർ';

  @override
  String get numberingApplyNote =>
      'പ്രിഫിക്സ് മാറ്റങ്ങൾ അടുത്ത പുതിയ രേഖ മുതൽ ബാധകമാകും.';

  @override
  String get invoicePrinter => 'ഇൻവോയ്സ് പ്രിന്റർ (A4)';

  @override
  String get receiptPrinter => 'രസീത് പ്രിന്റർ (തെർമൽ)';

  @override
  String get labelPrinter => 'barcode ലേബൽ പ്രിന്റർ';

  @override
  String get printersNote =>
      'Windows പ്രിന്ററുകൾ, രസീത് വീതി, സേവ് & പ്രിന്റ് രീതി, A4 ലേബൽ അളവുകൾ തിരഞ്ഞെടുക്കുക.';

  @override
  String get languageDescription => 'AXIAL സ്ക്രീനുകളുടെ ഭാഷ തിരഞ്ഞെടുക്കുക.';

  @override
  String get setupTitle => 'പ്രാരംഭ കട സജ്ജീകരണം';

  @override
  String get setupStepCompany => 'കമ്പനി വിവരങ്ങൾ';

  @override
  String get setupStepTaxAndRules => 'നികുതിയും നിയമങ്ങളും';

  @override
  String get setupStepNumberingAndLang => 'നമ്പറിംഗും ഭാഷയും';

  @override
  String setupStepCounter(String current, String total) {
    return 'ഘട്ടം $current / $total';
  }

  @override
  String get back => 'പിന്നോട്ട്';

  @override
  String get next => 'അടുത്തത്';

  @override
  String get finish => 'പൂർത്തിയാക്കുക';

  @override
  String get finishLater => 'പിന്നീട് പൂർത്തിയാക്കുക';

  @override
  String get brandingTitle => 'ബ്രാൻഡിംഗ് (ഉടമ മാത്രം)';

  @override
  String get brandingAppName => 'ആപ്ലിക്കേഷൻ പേര്';

  @override
  String get brandingAppLogo => 'ആപ്ലിക്കേഷൻ ലോഗോ';

  @override
  String get brandingNote => 'ലോഗിൻ സ്ക്രീനിലും മുകൾ ബാറിലും കാണിക്കുന്നു.';

  @override
  String get errDuplicateItemCode => 'ഈ ഇന കോഡ് ഇതിനകം ഉപയോഗിക്കുന്നു.';

  @override
  String get errPriceTooHigh => 'വില 1,00,00,000.00-ൽ കൂടരുത്.';

  @override
  String get errQtyTooHigh => 'അളവ് 9,999,999.999-ൽ കൂടരുത്.';

  @override
  String get errNoteRequired => 'ഒരു കുറിപ്പ് ആവശ്യമാണ്.';

  @override
  String get errWalkInProtected =>
      'Walk-in ഉപഭോക്താവിനെ നിർത്താനോ പേര് മാറ്റാനോ കഴിയില്ല.';

  @override
  String get errInvalidUnit => 'സാധുവായ ഒരു യൂണിറ്റ് തിരഞ്ഞെടുക്കുക.';

  @override
  String get errItemNotFound => 'ഇനം കണ്ടെത്തിയില്ല.';

  @override
  String get errPartyNotFound => 'പാർട്ടിയെ കണ്ടെത്തിയില്ല.';

  @override
  String get errBarcodeTooLong => 'barcode 1 മുതൽ 40 വരെ അക്ഷരങ്ങളാകണം.';

  @override
  String get errPriceNegative => 'വില നെഗറ്റീവാകാൻ കഴിയില്ല.';

  @override
  String get errInvalidItemCode => 'ഇന കോഡ് പരമാവധി 30 അക്ഷരങ്ങളായിരിക്കണം.';

  @override
  String get errAmountTooHigh => 'തുക അനുവദനീയമായ പരിധി കവിയുന്നു.';

  @override
  String get errTooManyLines =>
      'ഒരു രേഖയിൽ പരമാവധി 200 ഇനങ്ങൾ മാത്രം ചേർക്കാം.';

  @override
  String get errPartyNotCustomer => 'തിരഞ്ഞെടുത്ത പാർട്ടി ഒരു ഉപഭോക്താവല്ല.';

  @override
  String get errInvalidPaymentMode =>
      'സാധുവായ പേയ്‌മെന്റ് രീതി തിരഞ്ഞെടുക്കുക.';

  @override
  String get errNotesTooLong => 'കുറിപ്പുകൾ പരമാവധി 500 അക്ഷരങ്ങളായിരിക്കണം.';

  @override
  String get errReasonRequired => 'കാരണം (1 മുതൽ 200 അക്ഷരങ്ങൾ) ആവശ്യമാണ്.';

  @override
  String get errDateOtherYear =>
      'തിരുത്തിയ രേഖ തീയതി അതേ സാമ്പത്തിക വർഷത്തിലായിരിക്കണം.';

  @override
  String get errInvoiceNotFound => 'ഇൻവോയ്സ് കണ്ടെത്തിയില്ല.';

  @override
  String get addItem => 'ഇനം ചേർക്കുക';

  @override
  String get editItem => 'ഇനം തിരുത്തുക';

  @override
  String get saveAndAddAnother => 'സേവ് ചെയ്ത് മറ്റൊന്ന് ചേർക്കുക';

  @override
  String get searchItemsHint => 'പേര്, കോഡ്, അല്ലെങ്കിൽ barcode വഴി തിരയുക...';

  @override
  String get lowStockOnly => 'കുറഞ്ഞ സ്റ്റോക്ക്';

  @override
  String get showInactive => 'നിഷ്ക്രിയമായവ കാണിക്കുക';

  @override
  String get lowStockBadge => 'കുറവ്';

  @override
  String get noItemsFound => 'ഇനങ്ങൾ കണ്ടെത്തിയില്ല.';

  @override
  String get itemCode => 'ഇന കോഡ് (ഐച്ഛികം)';

  @override
  String get barcode => 'barcode (AX... കിട്ടാൻ ഒഴിച്ചിടുക)';

  @override
  String get generate => 'നിർമ്മിക്കുക';

  @override
  String get hsnCode => 'HSN കോഡ്';

  @override
  String get unitLabel => 'യൂണിറ്റ്';

  @override
  String get purchasePrice => 'വാങ്ങൽ വില';

  @override
  String get sellingPrice => 'വിൽപ്പന വില';

  @override
  String get mrpLabel => 'MRP';

  @override
  String get taxRateLabel => 'നികുതി നിരക്ക്';

  @override
  String get openingStock => 'ആരംഭ സ്റ്റോക്ക്';

  @override
  String get reorderLevel => 'റീഓർഡർ നില';

  @override
  String get stockLabel => 'സ്റ്റോക്ക്';

  @override
  String get adjustStock => 'സ്റ്റോക്ക് ക്രമീകരിക്കുക';

  @override
  String get stockHistory => 'സ്റ്റോക്ക് ചരിത്രം';

  @override
  String get currentStock => 'നിലവിലെ സ്റ്റോക്ക്';

  @override
  String get newStock => 'പുതിയ സ്റ്റോക്ക്';

  @override
  String get noteLabel => 'കുറിപ്പ്';

  @override
  String get stockIn => 'വരവ്';

  @override
  String get stockOut => 'ചെലവ്';

  @override
  String get balanceLabel => 'ബാലൻസ്';

  @override
  String get moveTypeLabel => 'തരം';

  @override
  String get noMovementsFound => 'സ്റ്റോക്ക് നീക്കങ്ങൾ കണ്ടെത്തിയില്ല.';

  @override
  String get customersTab => 'ഉപഭോക്താക്കൾ';

  @override
  String get suppliersTab => 'വിതരണക്കാർ';

  @override
  String get addParty => 'പാർട്ടി ചേർക്കുക';

  @override
  String get editParty => 'പാർട്ടി തിരുത്തുക';

  @override
  String get partyType => 'പാർട്ടി തരം';

  @override
  String get partyCustomer => 'ഉപഭോക്താവ്';

  @override
  String get partySupplier => 'വിതരണക്കാരൻ';

  @override
  String get partyBoth => 'രണ്ടും';

  @override
  String get searchPartiesHint => 'പേരോ ഫോണോ വഴി തിരയുക...';

  @override
  String get noPartiesFound => 'പാർട്ടികളെ കണ്ടെത്തിയില്ല.';

  @override
  String get duplicatePhoneTitle => 'ആവർത്തിച്ച ഫോൺ നമ്പർ';

  @override
  String duplicatePhoneBody(String names) {
    return 'ഈ ഫോൺ നമ്പറുള്ള സജീവ പാർട്ടി ഇതിനകം ഉണ്ട് ($names). സേവ് ചെയ്യണോ?';
  }

  @override
  String get saveAnyway => 'എന്തായാലും സേവ് ചെയ്യുക';

  @override
  String get salesOpenSetup => 'സജ്ജീകരണം തുറക്കുക';

  @override
  String get salesInvoiceNumber => 'ഇൻവോയ്സ് നം.';

  @override
  String get salesCustomer => 'ഉപഭോക്താവ്';

  @override
  String get salesSearchCustomerHint => 'പേരോ ഫോണോ വഴി ഉപഭോക്താവിനെ തിരയുക...';

  @override
  String get salesAddCustomerTooltip => 'ഉപഭോക്താവിനെ ചേർക്കുക';

  @override
  String get salesSearchItemHint => 'പേര്, കോഡ് അല്ലെങ്കിൽ barcode സ്കാൻ...';

  @override
  String get salesGridNo => 'നം.';

  @override
  String get salesGridItem => 'ഇനം';

  @override
  String get salesGridHsn => 'HSN';

  @override
  String get salesGridQty => 'അളവ്';

  @override
  String get salesGridUnit => 'യൂണിറ്റ്';

  @override
  String get salesGridRate => 'നിരക്ക്';

  @override
  String get salesGridDiscount => 'ഡിസ്കൗണ്ട്';

  @override
  String get salesGridTax => 'നികുതി %';

  @override
  String get salesGridAmount => 'തുക';

  @override
  String get salesRemoveLineTooltip => 'വരി നീക്കം ചെയ്യുക';

  @override
  String get salesNoLinesHint =>
      'വരികൾ ചേർക്കാൻ ഇനം തിരയുക അല്ലെങ്കിൽ സ്കാൻ ചെയ്യുക.';

  @override
  String get salesSubtotal => 'ഉപ ആകെ';

  @override
  String get salesDiscountTotal => 'ഡിസ്കൗണ്ട്';

  @override
  String get salesTaxableTotal => 'നികുതി വിധേയ തുക';

  @override
  String get salesCgst => 'CGST';

  @override
  String get salesSgst => 'SGST';

  @override
  String get salesIgst => 'IGST';

  @override
  String get salesRoundOff => 'റൗണ്ട് ഓഫ്';

  @override
  String get salesGrandTotal => 'ആകെ തുക';

  @override
  String get salesPaymentMode => 'പേയ്‌മെന്റ് രീതി';

  @override
  String get salesPayCash => 'പണം';

  @override
  String get salesPayUpi => 'UPI';

  @override
  String get salesPayCard => 'കാർഡ്';

  @override
  String get salesPayCredit => 'കടം';

  @override
  String get salesNotesLabel => 'കുറിപ്പുകൾ (ഐച്ഛികം)';

  @override
  String get salesSaveBtn => 'സേവ് ചെയ്യുക (F5)';

  @override
  String get salesSaveAndPrintBtn => 'സേവ് & പ്രിന്റ് (F8)';

  @override
  String get salesPrintLaterTooltip =>
      'ഇൻവോയ്സ് സേവ് ചെയ്ത് ഉടൻ പ്രിന്റ് ചെയ്യുക (F8)';

  @override
  String get salesClearBtn => 'മായ്ക്കുക';

  @override
  String get salesClearTitle => 'ഇൻവോയ്സ് മായ്ക്കണോ?';

  @override
  String get salesClearConfirm =>
      'നിലവിലെ ഇൻവോയ്സ് വരികൾ ഉപേക്ഷിച്ച് വീണ്ടും തുടങ്ങണോ?';

  @override
  String get salesClockWarningTitle => 'സമയ മുന്നറിയിപ്പ്';

  @override
  String get salesClockWarningConfirm =>
      'കമ്പ്യൂട്ടർ തീയതി അവസാന സേവ് ചെയ്ത ഇൻവോയ്സിനേക്കാൾ പഴയതാണ്. സേവ് ചെയ്യണോ?';

  @override
  String salesSavedWithNo(String number) {
    return '$number സേവ് ചെയ്തു.';
  }

  @override
  String salesEditingTitle(String number) {
    return 'ഇൻവോയ്സ് തിരുത്തുക $number';
  }

  @override
  String get salesStatusAll => 'എല്ലാം';

  @override
  String get salesStatusCancelled => 'റദ്ദാക്കിയവ';

  @override
  String get salesFromDate => 'മുതൽ';

  @override
  String get salesToDate => 'വരെ';

  @override
  String get salesListSearchHint => 'ഇൻവോയ്സ് നമ്പറോ ഉപഭോക്താവോ തിരയുക...';

  @override
  String get salesViewAction => 'കാണുക';

  @override
  String get salesPrintAction => 'പ്രിന്റ്';

  @override
  String get salesCancelInvoiceTitle => 'ഇൻവോയ്സ് റദ്ദാക്കുക';

  @override
  String get salesCancelReasonLabel => 'റദ്ദാക്കാനുള്ള കാരണം';

  @override
  String get salesCancelInvoiceConfirm => 'ഇൻവോയ്സ് റദ്ദാക്കുക';

  @override
  String get salesCancelledDone => 'ഇൻവോയ്സ് റദ്ദാക്കി.';

  @override
  String get salesDetailTitle => 'ഇൻവോയ്സ് വിവരങ്ങൾ';

  @override
  String get salesNoInvoicesFound => 'ഇൻവോയ്സുകൾ കണ്ടെത്തിയില്ല.';

  @override
  String salesListFooterCount(String count) {
    return '$count ഇൻവോയ്സുകൾ';
  }

  @override
  String salesListActiveTotal(String amount) {
    return 'സജീവ ആകെ: $amount';
  }

  @override
  String get salesListLatest200 => 'ഏറ്റവും പുതിയ 200 എണ്ണം കാണിക്കുന്നു';

  @override
  String salesStockLineHint(String qty) {
    return 'സ്റ്റോക്ക്: $qty';
  }

  @override
  String salesStateBadge(String state) {
    return 'സംസ്ഥാനം: $state';
  }

  @override
  String get errPartyNotSupplier => 'തിരഞ്ഞെടുത്ത പാർട്ടി ഒരു വിതരണക്കാരനല്ല.';

  @override
  String get errSupplierInvoiceRequired =>
      'വിതരണക്കാരന്റെ ഇൻവോയ്സ് നമ്പർ (1 മുതൽ 30 അക്ഷരങ്ങൾ) ആവശ്യമാണ്.';

  @override
  String errEditStockSold(String item) {
    return 'സേവ് ചെയ്യാനാകില്ല: $item-ന്റെ സ്റ്റോക്ക് പൂജ്യത്തിന് താഴെയാകും.';
  }

  @override
  String get purchasesTitle => 'വാങ്ങൽ';

  @override
  String get purchasesNewTitle => 'പുതിയ വാങ്ങൽ';

  @override
  String get purchasesNewBtn => 'പുതിയ വാങ്ങൽ';

  @override
  String purchasesEditingTitle(String number) {
    return 'വാങ്ങൽ തിരുത്തുക $number';
  }

  @override
  String get purchasesEntryNoLabel => 'എൻട്രി നം.';

  @override
  String get purchasesSupplierLabel => 'വിതരണക്കാരൻ';

  @override
  String get purchasesSupplierHint => 'പേരോ ഫോണോ വഴി വിതരണക്കാരനെ തിരയുക...';

  @override
  String get purchasesAddSupplier => 'വിതരണക്കാരനെ ചേർക്കുക';

  @override
  String get purchasesSupplierInvNoLabel => 'വിതരണക്കാരന്റെ ഇൻവോയ്സ് നം.';

  @override
  String get purchasesSupplierInvNoHint => 'ഉദാ. INV-2026-042';

  @override
  String get purchasesItemSearchHint =>
      'barcode സ്കാൻ അല്ലെങ്കിൽ ഇനം തിരയുക...';

  @override
  String get purchasesCostRateColumn => 'വാങ്ങൽ നിരക്ക്';

  @override
  String purchasesCostLineHint(String amount) {
    return 'ചെലവ്: $amount';
  }

  @override
  String get purchasesUpdateItemPrices => 'ഇനങ്ങളുടെ വാങ്ങൽ വില പുതുക്കുക';

  @override
  String get purchasesUpdateItemPricesEditNote =>
      'തിരുത്തുമ്പോൾ ഇനങ്ങളുടെ വാങ്ങൽ വില മാറില്ല.';

  @override
  String get purchasesDuplicateSupplierInvTitle =>
      'ആവർത്തിച്ച വിതരണക്കാരന്റെ ഇൻവോയ്സ്';

  @override
  String purchasesDuplicateSupplierInvConfirm(String number, String supplier) {
    return '$supplier-ന് വേണ്ടി $number ഇൻവോയ്സ് ഇതിനകം ചേർത്തിട്ടുണ്ട്. സേവ് ചെയ്യണോ?';
  }

  @override
  String get purchasesClearTitle => 'വാങ്ങൽ മായ്ക്കണോ?';

  @override
  String get purchasesClearConfirm =>
      'നിലവിലെ വാങ്ങൽ വരികൾ ഉപേക്ഷിച്ച് വീണ്ടും തുടങ്ങണോ?';

  @override
  String get purchasesClockWarningConfirm =>
      'കമ്പ്യൂട്ടർ തീയതി അവസാന സേവ് ചെയ്ത വാങ്ങലിനേക്കാൾ പഴയതാണ്. സേവ് ചെയ്യണോ?';

  @override
  String get purchasesListSearchHint =>
      'എൻട്രി നം., വിതരണക്കാരൻ, അല്ലെങ്കിൽ ഇൻവോയ്സ് നം. തിരയുക...';

  @override
  String get purchasesCancelTitle => 'വാങ്ങൽ റദ്ദാക്കുക';

  @override
  String get purchasesCancelConfirm => 'വാങ്ങൽ റദ്ദാക്കുക';

  @override
  String get purchasesCancelledDone => 'വാങ്ങൽ റദ്ദാക്കി.';

  @override
  String get purchasesDetailTitle => 'വാങ്ങൽ വിവരങ്ങൾ';

  @override
  String get purchasesNoPurchasesFound => 'വാങ്ങലുകൾ കണ്ടെത്തിയില്ല.';

  @override
  String purchasesListFooterCount(String count) {
    return '$count വാങ്ങലുകൾ';
  }

  @override
  String get purchasesSupplierNotFound =>
      'പൊരുത്തമുള്ള വിതരണക്കാരനെ കണ്ടെത്തിയില്ല';

  @override
  String get errInvalidDateRange =>
      'ആരംഭ തീയതി അവസാന തീയതിക്ക് ശേഷമല്ലാത്ത സാധുവായ പരിധി തിരഞ്ഞെടുക്കുക.';

  @override
  String get errExportFailed =>
      'ഫയൽ സേവ് ചെയ്യാനായില്ല. ഫോൾഡർ അനുമതി പരിശോധിക്കുക.';

  @override
  String get reportsTitle => 'റിപ്പോർട്ടുകൾ';

  @override
  String get reportsSalesRegister => 'വിൽപ്പന രജിസ്റ്റർ';

  @override
  String get reportsPurchaseRegister => 'വാങ്ങൽ രജിസ്റ്റർ';

  @override
  String get reportsGstSummary => 'GST സംഗ്രഹം';

  @override
  String get reportsHsnSummary => 'HSN സംഗ്രഹം';

  @override
  String get reportsSalesRegisterDesc =>
      'ഉപഭോക്താവിന്റെ GSTIN-ഉം നികുതി വിവരങ്ങളും ഉൾപ്പെടുന്ന വിൽപ്പന ഇൻവോയ്സുകൾ.';

  @override
  String get reportsPurchaseRegisterDesc =>
      'വിതരണക്കാരന്റെ ബിൽ നമ്പറും ഇൻപുട്ട് GST-യും ഉൾപ്പെടുന്ന വാങ്ങലുകൾ.';

  @override
  String get reportsGstSummaryDesc =>
      'CGST, SGST, IGST എന്നിവയിലെ ഔട്ട്പുട്ട് vs ഇൻപുട്ട് നികുതി താരതമ്യം.';

  @override
  String get reportsHsnSummaryDesc =>
      'HSN-ഉം നിരക്കും അനുസരിച്ച് വിൽപ്പന അളവും നികുതിയും.';

  @override
  String get reportsColDate => 'തീയതി';

  @override
  String get reportsColInvoiceNo => 'ഇൻവോയ്സ് നം.';

  @override
  String get reportsColEntryNo => 'എൻട്രി നം.';

  @override
  String get reportsColCustomer => 'ഉപഭോക്താവ്';

  @override
  String get reportsColSupplier => 'വിതരണക്കാരൻ';

  @override
  String get reportsColSupplierInvNo => 'വിതരണ ഇൻവോയ്സ് നം.';

  @override
  String get reportsColGstin => 'GSTIN';

  @override
  String get reportsColTaxable => 'നികുതി അടിസ്ഥാനം';

  @override
  String get reportsColCgst => 'CGST';

  @override
  String get reportsColSgst => 'SGST';

  @override
  String get reportsColIgst => 'IGST';

  @override
  String get reportsColTotal => 'ആകെ';

  @override
  String get reportsColHead => 'വിഭാഗം';

  @override
  String get reportsColOutputTax => 'ഔട്ട്പുട്ട് നികുതി';

  @override
  String get reportsColInputTax => 'ഇൻപുട്ട് നികുതി';

  @override
  String get reportsColNet => 'അറ്റ തുക';

  @override
  String get reportsColHsn => 'HSN';

  @override
  String get reportsColItems => 'ഇനങ്ങൾ';

  @override
  String get reportsColUnit => 'യൂണിറ്റ്';

  @override
  String get reportsColTotalQty => 'ആകെ അളവ്';

  @override
  String get reportsColTaxRate => 'നികുതി നിരക്ക്';

  @override
  String get reportsColTotalTax => 'ആകെ നികുതി';

  @override
  String get reportsRangeToday => 'ഇന്ന്';

  @override
  String get reportsRangeThisMonth => 'ഈ മാസം';

  @override
  String get reportsRangeLastMonth => 'കഴിഞ്ഞ മാസം';

  @override
  String get reportsRangeThisFy => 'ഈ സാമ്പത്തിക വർഷം';

  @override
  String get reportsRangeCustom => 'ഇഷ്ടമുള്ള തീയതി';

  @override
  String get reportsShowBtn => 'കാണിക്കുക';

  @override
  String get reportsExportPdf => 'PDF എക്സ്പോർട്ട്';

  @override
  String get reportsExportCsv => 'CSV എക്സ്പോർട്ട്';

  @override
  String reportsExportSuccess(String file) {
    return '$file എക്സ്പോർട്ട് ചെയ്തു.';
  }

  @override
  String get reportsEmptyState => 'ഈ തീയതികളിൽ വിവരങ്ങളില്ല.';

  @override
  String get reportsOpenBtn => 'തുറക്കുക';

  @override
  String get dashboardTitle => 'ഡാഷ്ബോർഡ്';

  @override
  String get dashboardTodaySales => 'ഇന്നത്തെ വിൽപ്പന';

  @override
  String get dashboardMonthSales => 'ഈ മാസത്തെ വിൽപ്പന';

  @override
  String get dashboardMonthPurchases => 'ഈ മാസത്തെ വാങ്ങൽ';

  @override
  String get dashboardGrossProfit => 'മൊത്ത ലാഭം (മാസം)';

  @override
  String get dashboardMargin => 'ലാഭ ശതമാനം %';

  @override
  String get dashboardLowStockCount => 'സ്റ്റോക്ക് കുറഞ്ഞ ഇനങ്ങൾ';

  @override
  String dashboardInvoicesCount(String count) {
    return '$count ഇൻവോയ്സുകൾ';
  }

  @override
  String get dashboardLast7Days => 'കഴിഞ്ഞ 7 ദിവസത്തെ വിൽപ്പന';

  @override
  String get dashboardTopItems => 'മികച്ച 5 ഇനങ്ങൾ (ഈ മാസം)';

  @override
  String get dashboardLowStockList => 'കുറഞ്ഞ സ്റ്റോക്ക്';

  @override
  String get dashboardOpenItems => 'ഇനങ്ങൾ തുറക്കുക';

  @override
  String get dashboardRefresh => 'പുതുക്കുക';

  @override
  String get dashboardNoSalesYet => 'ഈ മാസം വിൽപ്പന രേഖപ്പെടുത്തിയിട്ടില്ല.';

  @override
  String get dashboardAllStockOk =>
      'എല്ലാ സജീവ ഇനങ്ങൾക്കും ആവശ്യമായ സ്റ്റോക്ക് ഉണ്ട്.';

  @override
  String get errTooManyRowsForPdf =>
      'PDF-ന് വരികൾ കൂടുതലാണ്. CSV ഉപയോഗിക്കുക അല്ലെങ്കിൽ കുറഞ്ഞ തീയതി തിരഞ്ഞെടുക്കുക.';

  @override
  String get errInvalidLabelSetting =>
      'ലേബൽ അളവുകൾ അനുവദനീയമായ പരിധിക്ക് പുറത്താണ്.';

  @override
  String get errLabelLayoutTooBig => 'ലേബൽ ഗ്രിഡ് A4 പേജിൽ ഒതുങ്ങുന്നില്ല.';

  @override
  String get errTooManyLabels => 'ലേബലുകൾ കൂടുതലാണ് (ഒരിക്കൽ പരമാവധി 5,000).';

  @override
  String get errNoBarcodeItems => 'തിരഞ്ഞെടുത്ത ഇനങ്ങളിലൊന്നിനും barcode ഇല്ല.';

  @override
  String get printAskEveryTime => 'ഓരോ തവണയും ചോദിക്കുക (പ്രിന്റ് ഡയലോഗ്)';

  @override
  String printPrinterNotFoundOption(String name) {
    return '$name (കണ്ടെത്തിയില്ല)';
  }

  @override
  String get printRefreshPrinters => 'പ്രിന്ററുകൾ പുതുക്കുക';

  @override
  String get printTestPrint => 'ടെസ്റ്റ് പ്രിന്റ്';

  @override
  String get printTestSuccess => 'ടെസ്റ്റ് പ്രിന്റ് അയച്ചു.';

  @override
  String get printReceiptWidth => 'രസീത് വീതി';

  @override
  String get printReceipt58 => '58 mm';

  @override
  String get printReceipt80 => '80 mm';

  @override
  String get printAfterSaveType => 'സേവ് & പ്രിന്റ് രീതി';

  @override
  String get printFormatA4 => 'A4 ഇൻവോയ്സ്';

  @override
  String get printFormatReceipt => 'രസീത്';

  @override
  String get printLabelGridTitle => 'barcode ലേബൽ ഷീറ്റ് (A4)';

  @override
  String get printLabelColumns => 'നിരകൾ';

  @override
  String get printLabelRows => 'വരികൾ';

  @override
  String get printLabelWidthMm => 'ലേബൽ വീതി (mm)';

  @override
  String get printLabelHeightMm => 'ലേബൽ ഉയരം (mm)';

  @override
  String get printLabelMarginTopMm => 'മുകൾ മാർജിൻ (mm)';

  @override
  String get printLabelMarginLeftMm => 'ഇടത് മാർജിൻ (mm)';

  @override
  String get printLabelGapXMm => 'തിരശ്ചീന വിടവ് (mm)';

  @override
  String get printLabelGapYMm => 'ലംബ വിടവ് (mm)';

  @override
  String get printResetLabelDefaults => 'ഡിഫോൾട്ടിലേക്ക് മാറ്റുക';

  @override
  String get printInvoiceLanguage => 'ഇൻവോയ്സ് & രസീത് ഭാഷ';

  @override
  String get printInvoiceLanguageDesc =>
      'A4 ഇൻവോയ്സിലും തെർമൽ രസീതിലും പ്രിന്റ് ചെയ്യുന്ന ഭാഷ.';

  @override
  String get printPreviewBtn => 'പ്രിവ്യൂ';

  @override
  String get printPrintBtn => 'പ്രിന്റ്';

  @override
  String get printSaveAsPdfBtn => 'PDF ആയി സേവ് ചെയ്യുക';

  @override
  String get printUseDialogInstead => 'പ്രിന്റ് ഡയലോഗ് ഉപയോഗിക്കുക';

  @override
  String printUseDialogPrompt(String name) {
    return '$name പ്രിന്റർ കണ്ടെത്തിയില്ല. Windows പ്രിന്റ് ഡയലോഗ് ഉപയോഗിക്കണോ?';
  }

  @override
  String get printSavedButPrintFailedTitle => 'പ്രിന്റിംഗ് പരാജയപ്പെട്ടു';

  @override
  String printSavedButPrintFailedBody(String invoiceNo, String reason) {
    return 'ഇൻവോയ്സ് $invoiceNo സേവ് ചെയ്തു. പ്രിന്റിംഗ് പരാജയപ്പെട്ടു: $reason';
  }

  @override
  String get printRetry => 'വീണ്ടും ശ്രമിക്കുക';

  @override
  String get printSent => 'പ്രിന്ററിലേക്ക് അയച്ചു.';

  @override
  String printPdfSaved(String file) {
    return '$file സേവ് ചെയ്തു.';
  }

  @override
  String get labelsPrintBtn => 'ലേബലുകൾ പ്രിന്റ് ചെയ്യുക';

  @override
  String get labelsDialogTitle => 'barcode ലേബലുകൾ പ്രിന്റ് ചെയ്യുക';

  @override
  String get labelsCopiesColumn => 'പകർപ്പുകൾ';

  @override
  String get labelsCopiesEqStock => 'പകർപ്പുകൾ = സ്റ്റോക്ക്';

  @override
  String get labelsCopiesAllStock => 'എല്ലാ പകർപ്പുകളും = സ്റ്റോക്ക്';

  @override
  String get labelsPriceSource => 'വില സ്രോതസ്സ്';

  @override
  String get labelsSellingPrice => 'വിൽപ്പന വില';

  @override
  String get labelsMrpPrice => 'MRP';

  @override
  String get labelsStartPosition => 'ആരംഭ സ്ഥാനം';

  @override
  String labelsNoBarcodeWarning(String items) {
    return 'ഒഴിവാക്കി (barcode ഇല്ല): $items';
  }

  @override
  String get itemsSelectAll => 'എല്ലാം തിരഞ്ഞെടുക്കുക';

  @override
  String get itemsAddWithBarcode => 'ഈ barcode ഉപയോഗിച്ച് ഇനം ചേർക്കുക';

  @override
  String errPrinterOffline(String name) {
    return '$name പ്രിന്റർ ഓഫ്‌ലൈനിലാണ് അല്ലെങ്കിൽ തയ്യാറല്ല.';
  }

  @override
  String printPrinterOfflineOption(String name) {
    return '$name (ഓഫ്‌ലൈൻ)';
  }

  @override
  String get errBackupFolder =>
      'ബാക്കപ്പ് ഫോൾഡർ സൃഷ്ടിക്കാനോ തുറക്കാനോ കഴിഞ്ഞില്ല.';

  @override
  String get errRestoreConfirm =>
      'സ്ഥിരീകരിക്കാൻ വലിയക്ഷരത്തിൽ RESTORE എന്ന് ടൈപ്പ് ചെയ്യുക.';

  @override
  String get restoreCompletedToast =>
      'ബാക്കപ്പിൽ നിന്ന് ഡാറ്റാബേസ് പുനഃസ്ഥാപിച്ചു.';

  @override
  String get restoreFailedToast =>
      'പുനഃസ്ഥാപിക്കൽ പരാജയപ്പെട്ടു. പഴയ ഡാറ്റ സൂക്ഷിച്ചിട്ടുണ്ട്.';

  @override
  String get backupTitle => 'ബാക്കപ്പും പുനഃസ്ഥാപിക്കലും';

  @override
  String get backupNoBackupYet => 'ഇതുവരെ ബാക്കപ്പില്ല';

  @override
  String get backupLastBackupLabel => 'അവസാന വിജയകരമായ ബാക്കപ്പ്';

  @override
  String get backupFolderLabel => 'ബാക്കപ്പ് ഫോൾഡർ';

  @override
  String get backupChooseFolder => 'ഫോൾഡർ തിരഞ്ഞെടുക്കുക';

  @override
  String get backupNowButton => 'ഇപ്പോൾ ബാക്കപ്പ് എടുക്കുക';

  @override
  String get backupUsbDrivesLabel => 'കണ്ടെത്തിയ USB / ഡ്രൈവുകൾ';

  @override
  String get backupRestoreButton => 'ഫയലിൽ നിന്ന് പുനഃസ്ഥാപിക്കുക';

  @override
  String get backupUnencryptedNote =>
      'ബാക്കപ്പുകൾ എൻക്രിപ്റ്റ് ചെയ്തതല്ല. USB ഡ്രൈവിലോ മറ്റൊരു PC-യിലോ സുരക്ഷിതമായി സൂക്ഷിക്കുക.';

  @override
  String get backupRecentTitle => 'സമീപകാല ബാക്കപ്പുകൾ';

  @override
  String get backupNoHistoryYet => 'ഇതുവരെ ബാക്കപ്പുകൾ രേഖപ്പെടുത്തിയിട്ടില്ല.';

  @override
  String get backupColTime => 'സമയം';

  @override
  String get backupColType => 'തരം';

  @override
  String get backupColStatus => 'നില';

  @override
  String get backupColPath => 'ഫയൽ പാത്ത്';

  @override
  String get backupStatusOk => 'ശരി';

  @override
  String get backupStatusFailed => 'പരാജയപ്പെട്ടു';

  @override
  String get backupTypeManual => 'മാനുവൽ';

  @override
  String get backupTypePreRestore => 'റീസ്റ്റോറിന് മുമ്പ്';

  @override
  String get backupRestoreConfirmTitle => 'ബാക്കപ്പ് പുനഃസ്ഥാപിക്കണോ?';

  @override
  String get backupRestoreWarning =>
      'ആപ്പ് റീസ്റ്റാർട്ട് ചെയ്യുമ്പോൾ ഈ ബാക്കപ്പിന് ശേഷം നൽകിയ എല്ലാ ഡാറ്റയും മാറും.';

  @override
  String get backupRestoreFileName => 'ഫയൽ';

  @override
  String get backupRestoreFileSize => 'വലിപ്പം';

  @override
  String get backupRestoreInvoiceCount => 'വിൽപ്പന ഇൻവോയ്സുകൾ';

  @override
  String get backupRestoreFileDate => 'ഫയൽ തീയതി';

  @override
  String get backupRestoreTypeLabel =>
      'സ്ഥിരീകരിക്കാൻ RESTORE എന്ന് ടൈപ്പ് ചെയ്യുക';

  @override
  String get backupRestoreAction => 'പുനഃസ്ഥാപിച്ച് റീസ്റ്റാർട്ട് ചെയ്യുക';

  @override
  String get backupReminderNone =>
      'ഇതുവരെ ബാക്കപ്പ് എടുത്തിട്ടില്ല. കടയിലെ ഡാറ്റ പതിവായി ബാക്കപ്പ് ചെയ്യുക.';

  @override
  String backupReminderOld(String days) {
    return 'അവസാന ബാക്കപ്പ് എടുത്തിട്ട് $days ദിവസമായി. പതിവായി ബാക്കപ്പ് ചെയ്യുക.';
  }

  @override
  String get backupReminderAction => 'ഇപ്പോൾ ബാക്കപ്പ് എടുക്കുക';

  @override
  String get auditLogNav => 'ഓഡിറ്റ് ലോഗ്';

  @override
  String get auditTitle => 'ഓഡിറ്റ് ലോഗ്';

  @override
  String get auditFilterUser => 'ഉപയോക്താവ്';

  @override
  String get auditAllUsers => 'എല്ലാ ഉപയോക്താക്കളും';

  @override
  String get auditClearFilters => 'ഫിൽട്ടർ മായ്ക്കുക';

  @override
  String get auditLimitNote => 'ഏറ്റവും പുതിയ 500 എൻട്രികൾ വരെ കാണിക്കുന്നു.';

  @override
  String get auditNoEntries => 'തിരഞ്ഞെടുത്ത ഫിൽട്ടറിൽ ഓഡിറ്റ് എൻട്രികളില്ല.';

  @override
  String get auditColTime => 'സമയം';

  @override
  String get auditColUser => 'ഉപയോക്താവ്';

  @override
  String get auditColAction => 'പ്രവർത്തി';

  @override
  String get auditColEntity => 'ഘടകം';

  @override
  String get auditColEntityId => 'ID';

  @override
  String get auditSystemUser => 'സിസ്റ്റം';

  @override
  String get auditDetailTitle => 'ഓഡിറ്റ് വിവരങ്ങൾ';

  @override
  String get auditOldData => 'മുമ്പ് (old JSON)';

  @override
  String get auditNewData => 'ശേഷം (new JSON)';

  @override
  String get auditNoJsonData => '(ഒന്നുമില്ല)';

  @override
  String get aboutNav => 'വിവരം';

  @override
  String get aboutTitle => 'AXIAL-നെക്കുറിച്ച്';

  @override
  String get aboutVersionLabel => 'പതിപ്പ്';

  @override
  String get aboutSchemaVersionLabel => 'ഡാറ്റാബേസ് സ്കീമ പതിപ്പ്';

  @override
  String get aboutDataFolderLabel => 'ഡാറ്റ ഫോൾഡർ';

  @override
  String get aboutSupportTitle => 'AXIAL സപ്പോർട്ട് വിവരങ്ങൾ';

  @override
  String get aboutSupportName => 'സപ്പോർട്ട് കോൺടാക്റ്റ് പേര്';

  @override
  String get aboutSupportPhone => 'സപ്പോർട്ട് ഫോൺ';

  @override
  String get aboutSupportEmpty => 'സജ്ജമാക്കിയിട്ടില്ല';

  @override
  String get close => 'അടയ്ക്കുക';

  @override
  String get errDemoNotEmpty =>
      'ഇൻവോയ്സുകൾ ഇതിനകം ഉള്ളതിനാൽ ഡെമോ ഡാറ്റ ലോഡ് ചെയ്യാനാകില്ല.';

  @override
  String get ownerMaintenanceTitle => 'പരിപാലനം';

  @override
  String get ownerRebuildStockBtn => 'സ്റ്റോക്ക് ആകെ പുതുക്കുക';

  @override
  String get ownerRebuildStockConfirm =>
      'മൂവ്‌മെന്റ് രേഖകളിൽ നിന്ന് എല്ലാ ഇനങ്ങളുടെയും സ്റ്റോക്ക് ആകെ വീണ്ടും കണക്കാക്കണോ?';

  @override
  String ownerRebuildStockDone(String count) {
    return 'സ്റ്റോക്ക് ആകെ പുതുക്കി ($count ഇനങ്ങൾ തിരുത്തി).';
  }

  @override
  String get ownerOpenLogsBtn => 'ലോഗ് ഫോൾഡർ തുറക്കുക';

  @override
  String get ownerDiagnosticsTitle => 'ഡയഗ്നോസ്റ്റിക്സ്';

  @override
  String get ownerDiagnosticsDesc =>
      'സപ്പോർട്ടിനായി ലോഗ് ഫയലുകൾ, ആപ്പ് പതിപ്പ്, സ്കീമ പതിപ്പ്, Windows പതിപ്പ്, ടേബിൾ എണ്ണം എന്നിവ ഒരു ഫോൾഡറിലേക്ക് എക്സ്പോർട്ട് ചെയ്യുക. ഡാറ്റാബേസ് ഫയൽ ഒരിക്കലും പകർത്തില്ല.';

  @override
  String get ownerExportDiagnosticsBtn => 'ഡയഗ്നോസ്റ്റിക്സ് എക്സ്പോർട്ട്';

  @override
  String ownerDiagnosticsExported(String folder) {
    return 'ഡയഗ്നോസ്റ്റിക്സ് $folder-ൽ സേവ് ചെയ്തു.';
  }

  @override
  String get ownerDemoTitle => 'ഡെമോ ഡാറ്റ';

  @override
  String get ownerDemoDesc =>
      'പ്രദർശനത്തിനായി കേരള GST ഇനങ്ങൾ (മലയാളം പേരുകൾ ഉൾപ്പെടെ), ഉപഭോക്താക്കൾ, വിതരണക്കാർ, വാങ്ങലുകൾ, 30 വിൽപ്പന ഇൻവോയ്സുകൾ എന്നിവ ചേർക്കുക.';

  @override
  String get ownerLoadDemoBtn => 'ഡെമോ ഡാറ്റ ലോഡ് ചെയ്യുക';

  @override
  String get ownerDemoLoaded => 'ഡെമോ ഡാറ്റ ലോഡ് ചെയ്തു.';

  @override
  String get ownerRemoveDemoBtn => 'ഡെമോ ഡാറ്റ നീക്കം ചെയ്യുക';

  @override
  String get ownerRemoveDemoConfirm =>
      'ഡെമോ ഡാറ്റ ലോഡ് ചെയ്ത ശേഷം നൽകിയ എല്ലാം പഴയ സ്നാപ്പ്ഷോട്ടിലേക്ക് മടങ്ങുമ്പോൾ നഷ്ടമാകും. സ്ഥിരീകരിക്കാൻ RESTORE എന്ന് ടൈപ്പ് ചെയ്യുക.';

  @override
  String get ownerVersionTitle => 'സിസ്റ്റം & ബിൽഡ് വിവരങ്ങൾ';
}
