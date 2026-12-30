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
  String get reportsRangeToday => 'Today';

  @override
  String get reportsRangeThisMonth => 'This month';

  @override
  String get reportsRangeLastMonth => 'Last month';

  @override
  String get reportsRangeThisFy => 'This financial year';

  @override
  String get reportsRangeCustom => 'Custom';

  @override
  String get reportsShowBtn => 'Show';

  @override
  String get reportsExportPdf => 'Export PDF';

  @override
  String get reportsExportCsv => 'Export CSV';

  @override
  String reportsExportSuccess(String file) {
    return 'Exported $file.';
  }

  @override
  String get reportsEmptyState => 'No records found for this date range.';

  @override
  String get reportsOpenBtn => 'Open';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String get dashboardTodaySales => 'Today sales';

  @override
  String get dashboardMonthSales => 'Month sales';

  @override
  String get dashboardMonthPurchases => 'Month purchases';

  @override
  String get dashboardGrossProfit => 'Gross profit (month)';

  @override
  String get dashboardMargin => 'Margin %';

  @override
  String get dashboardLowStockCount => 'Low stock items';

  @override
  String dashboardInvoicesCount(String count) {
    return '$count invoices';
  }

  @override
  String get dashboardLast7Days => 'Last 7 days sales';

  @override
  String get dashboardTopItems => 'Top 5 items (this month)';

  @override
  String get dashboardLowStockList => 'Low stock';

  @override
  String get dashboardOpenItems => 'Open Items';

  @override
  String get dashboardRefresh => 'Refresh';

  @override
  String get dashboardNoSalesYet => 'No sales recorded this month.';

  @override
  String get dashboardAllStockOk => 'All active items are above reorder level.';

  @override
  String get errTooManyRowsForPdf =>
      'Too many rows for a PDF. Use CSV or choose a shorter date range.';

  @override
  String get errInvalidLabelSetting =>
      'Label layout values are outside the allowed range.';

  @override
  String get errLabelLayoutTooBig => 'Label grid does not fit on an A4 page.';

  @override
  String get errTooManyLabels =>
      'Too many labels requested (maximum 5,000 per sheet print).';

  @override
  String get errNoBarcodeItems => 'None of the selected items have a barcode.';

  @override
  String get printAskEveryTime => 'Ask every time (print dialog)';

  @override
  String printPrinterNotFoundOption(String name) {
    return '$name (not found)';
  }

  @override
  String get printRefreshPrinters => 'Refresh printers';

  @override
  String get printTestPrint => 'Test print';

  @override
  String get printTestSuccess => 'Test print sent.';

  @override
  String get printReceiptWidth => 'Receipt width';

  @override
  String get printReceipt58 => '58 mm';

  @override
  String get printReceipt80 => '80 mm';

  @override
  String get printAfterSaveType => 'Save & Print default format';

  @override
  String get printFormatA4 => 'A4 invoice';

  @override
  String get printFormatReceipt => 'Receipt';

  @override
  String get printLabelGridTitle => 'Barcode label sheet (A4)';

  @override
  String get printLabelColumns => 'Columns';

  @override
  String get printLabelRows => 'Rows';

  @override
  String get printLabelWidthMm => 'Label width (mm)';

  @override
  String get printLabelHeightMm => 'Label height (mm)';

  @override
  String get printLabelMarginTopMm => 'Top margin (mm)';

  @override
  String get printLabelMarginLeftMm => 'Left margin (mm)';

  @override
  String get printLabelGapXMm => 'Horizontal gap (mm)';

  @override
  String get printLabelGapYMm => 'Vertical gap (mm)';

  @override
  String get printResetLabelDefaults => 'Reset to defaults';

  @override
  String get printInvoiceLanguage => 'Invoice & receipt language';

  @override
  String get printInvoiceLanguageDesc =>
      'Language printed on A4 tax invoices and thermal receipts.';

  @override
  String get printPreviewBtn => 'Preview';

  @override
  String get printPrintBtn => 'Print';

  @override
  String get printSaveAsPdfBtn => 'Save as PDF';

  @override
  String get printUseDialogInstead => 'Use print dialog';

  @override
  String printUseDialogPrompt(String name) {
    return 'Printer $name was not found. Use the Windows print dialog instead?';
  }

  @override
  String get printSavedButPrintFailedTitle => 'Printing failed';

  @override
  String printSavedButPrintFailedBody(String invoiceNo, String reason) {
    return 'Invoice $invoiceNo was saved. Printing failed: $reason';
  }

  @override
  String get printRetry => 'Retry';

  @override
  String get printSent => 'Sent to printer.';

  @override
  String printPdfSaved(String file) {
    return 'Saved $file.';
  }

  @override
  String get labelsPrintBtn => 'Print labels';

  @override
  String get labelsDialogTitle => 'Print barcode labels';

  @override
  String get labelsCopiesColumn => 'Copies';

  @override
  String get labelsCopiesEqStock => 'Copies = stock';

  @override
  String get labelsCopiesAllStock => 'Set all copies = stock';

  @override
  String get labelsPriceSource => 'Price source';

  @override
  String get labelsSellingPrice => 'Selling price';

  @override
  String get labelsMrpPrice => 'MRP';

  @override
  String get labelsStartPosition => 'Start position';

  @override
  String labelsNoBarcodeWarning(String items) {
    return 'Skipped (no barcode): $items';
  }

  @override
  String get itemsSelectAll => 'Select all';

  @override
  String get itemsAddWithBarcode => 'Add item with this barcode';

  @override
  String errPrinterOffline(String name) {
    return 'Printer $name is offline or not ready.';
  }

  @override
  String printPrinterOfflineOption(String name) {
    return '$name (offline)';
  }

  @override
  String get errBackupFolder => 'Could not create or access the backup folder.';

  @override
  String get errRestoreConfirm => 'Type RESTORE in capitals to confirm.';

  @override
  String get restoreCompletedToast => 'Database restored from backup.';

  @override
  String get restoreFailedToast =>
      'Restore failed. Your previous data was kept.';

  @override
  String get backupTitle => 'Backup & Restore';

  @override
  String get backupNoBackupYet => 'No backup yet';

  @override
  String get backupLastBackupLabel => 'Last successful backup';

  @override
  String get backupFolderLabel => 'Backup folder';

  @override
  String get backupChooseFolder => 'Choose folder';

  @override
  String get backupNowButton => 'Back up now';

  @override
  String get backupUsbDrivesLabel => 'Detected USB / drives';

  @override
  String get backupRestoreButton => 'Restore from file';

  @override
  String get backupUnencryptedNote =>
      'Backups are not encrypted. You can copy backup files to a USB drive or another PC — keep them in a safe place.';

  @override
  String get backupRecentTitle => 'Recent backups';

  @override
  String get backupNoHistoryYet => 'No backups recorded yet.';

  @override
  String get backupColTime => 'Time';

  @override
  String get backupColType => 'Type';

  @override
  String get backupColStatus => 'Status';

  @override
  String get backupColPath => 'File path';

  @override
  String get backupStatusOk => 'OK';

  @override
  String get backupStatusFailed => 'Failed';

  @override
  String get backupTypeManual => 'Manual';

  @override
  String get backupTypePreRestore => 'Pre-restore';

  @override
  String get backupRestoreConfirmTitle => 'Restore Backup?';

  @override
  String get backupRestoreWarning =>
      'All current data entered after this backup will be replaced when the app restarts.';

  @override
  String get backupRestoreFileName => 'File';

  @override
  String get backupRestoreFileSize => 'Size';

  @override
  String get backupRestoreInvoiceCount => 'Sales invoices';

  @override
  String get backupRestoreFileDate => 'File date';

  @override
  String get backupRestoreTypeLabel => 'Type RESTORE to confirm';

  @override
  String get backupRestoreAction => 'Restore & Restart';

  @override
  String get backupReminderNone =>
      'No backup has been taken yet. Back up your shop data regularly.';

  @override
  String backupReminderOld(String days) {
    return 'Last backup was $days days ago. Back up your shop data regularly.';
  }

  @override
  String get backupReminderAction => 'Back up now';

  @override
  String get auditLogNav => 'Audit Log';

  @override
  String get auditTitle => 'Audit Log';

  @override
  String get auditFilterUser => 'User';

  @override
  String get auditAllUsers => 'All users';

  @override
  String get auditClearFilters => 'Clear filters';

  @override
  String get auditLimitNote => 'Showing up to 500 newest entries.';

  @override
  String get auditNoEntries =>
      'No audit entries found for the selected filter.';

  @override
  String get auditColTime => 'Time';

  @override
  String get auditColUser => 'User';

  @override
  String get auditColAction => 'Action';

  @override
  String get auditColEntity => 'Entity';

  @override
  String get auditColEntityId => 'ID';

  @override
  String get auditSystemUser => 'System';

  @override
  String get auditDetailTitle => 'Audit Entry Details';

  @override
  String get auditOldData => 'Before (old JSON)';

  @override
  String get auditNewData => 'After (new JSON)';

  @override
  String get auditNoJsonData => '(none)';

  @override
  String get aboutNav => 'About';

  @override
  String get aboutTitle => 'About AXIAL';

  @override
  String get aboutVersionLabel => 'Version';

  @override
  String get aboutSchemaVersionLabel => 'Database schema version';

  @override
  String get aboutDataFolderLabel => 'Data folder';

  @override
  String get aboutSupportTitle => 'Axial support contact';

  @override
  String get aboutSupportName => 'Support contact name';

  @override
  String get aboutSupportPhone => 'Support phone';

  @override
  String get aboutSupportEmpty => 'Not configured';

  @override
  String get close => 'Close';

  @override
  String get errDemoNotEmpty =>
      'Cannot load demo data because invoices already exist.';

  @override
  String get ownerMaintenanceTitle => 'Maintenance';

  @override
  String get ownerRebuildStockBtn => 'Rebuild stock totals';

  @override
  String get ownerRebuildStockConfirm =>
      'Recalculate every item\'s stock total from its movement ledger?';

  @override
  String ownerRebuildStockDone(String count) {
    return 'Stock totals rebuilt ($count items corrected).';
  }

  @override
  String get ownerOpenLogsBtn => 'Open logs folder';

  @override
  String get ownerDiagnosticsTitle => 'Diagnostics';

  @override
  String get ownerDiagnosticsDesc =>
      'Export log files, app version, schema version, Windows version, and table counts into a folder for support. The database file is never copied.';

  @override
  String get ownerExportDiagnosticsBtn => 'Export diagnostics';

  @override
  String ownerDiagnosticsExported(String folder) {
    return 'Diagnostics saved to $folder.';
  }

  @override
  String get ownerDemoTitle => 'Demo Data';

  @override
  String get ownerDemoDesc =>
      'Populate sample Kerala GST items (with Malayalam names), customers, suppliers, purchases, and 30 sales invoices for demonstrations.';

  @override
  String get ownerLoadDemoBtn => 'Load demo data';

  @override
  String get ownerDemoLoaded => 'Demo data loaded.';

  @override
  String get ownerRemoveDemoBtn => 'Remove demo data';

  @override
  String get ownerRemoveDemoConfirm =>
      'Everything entered after loading demo data will be lost when the database restores to the pre-demo snapshot. Type RESTORE to confirm.';

  @override
  String get ownerVersionTitle => 'System & Build Info';
}
