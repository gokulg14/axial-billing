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
  String get settingsTabCompany => 'Company';

  @override
  String get settingsTabTaxRates => 'Tax Rates';

  @override
  String get settingsTabRules => 'Rules';

  @override
  String get settingsTabNumbering => 'Numbering';

  @override
  String get settingsTabPrinters => 'Printers';

  @override
  String get settingsTabLanguage => 'Language';

  @override
  String get companyName => 'Company name';

  @override
  String get email => 'Email';

  @override
  String get stateLabel => 'State';

  @override
  String get gstin => 'GSTIN (optional)';

  @override
  String get gstinValid => 'Valid GSTIN';

  @override
  String get gstinInvalidHint =>
      'Must be 15 characters starting with the selected state code.';

  @override
  String get invoiceFooter => 'Invoice footer';

  @override
  String get companyLogo => 'Company logo';

  @override
  String get chooseLogo => 'Choose Logo';

  @override
  String get clearLogo => 'Clear';

  @override
  String get noLogoSelected => 'No logo selected';

  @override
  String get addTaxRate => 'Add Tax Rate';

  @override
  String get editTaxRate => 'Edit Tax Rate';

  @override
  String get taxRateName => 'Tax name (leave blank for GST %)';

  @override
  String get taxPercent => 'Percentage (%)';

  @override
  String get percent => 'Percent';

  @override
  String get taxRateAdded => 'Tax rate added.';

  @override
  String get taxRateUpdated => 'Tax rate updated.';

  @override
  String get taxRateEnabled => 'Tax rate enabled.';

  @override
  String get taxRateDisabled => 'Tax rate disabled.';

  @override
  String get pricesIncludeTax => 'Prices include tax';

  @override
  String get pricesIncludeTaxHelp =>
      'Entered selling prices already include GST.';

  @override
  String get allowNegativeStock => 'Allow negative stock';

  @override
  String get allowNegativeStockHelp =>
      'Allow saving a sale even when stock falls below zero.';

  @override
  String get discountMode => 'Line discount mode';

  @override
  String get discountModeHelp =>
      'Choose how discounts are typed on each invoice line.';

  @override
  String get discountPercent => 'Percent (%)';

  @override
  String get discountAmount => 'Amount (Rs)';

  @override
  String get roundOff => 'Round off invoice total';

  @override
  String get roundOffHelp =>
      'Round final invoice grand total to the nearest rupee.';

  @override
  String get purchaseByUser => 'Allow Staff (User) to enter purchases';

  @override
  String get purchaseByUserHelp => 'Let User role accounts open New Purchase.';

  @override
  String get receiptWidthMm => 'Thermal receipt width';

  @override
  String get receiptWidthHelp => 'Paper roll width used for thermal receipts.';

  @override
  String get receiptWidth58 => '58 mm';

  @override
  String get receiptWidth80 => '80 mm';

  @override
  String get idleLockMinutes => 'Idle lock minutes (0 = off)';

  @override
  String get idleLockHelp =>
      'Minutes of inactivity before locking (reserved for Phase 2).';

  @override
  String get salesPrefix => 'Sales prefix';

  @override
  String get purchasePrefix => 'Purchase prefix';

  @override
  String get salesNumberPreview => 'Next sales number';

  @override
  String get purchaseNumberPreview => 'Next purchase number';

  @override
  String get numberingApplyNote =>
      'Prefix changes apply to the next newly created document.';

  @override
  String get invoicePrinter => 'Default invoice printer (A4)';

  @override
  String get receiptPrinter => 'Default receipt printer (thermal)';

  @override
  String get labelPrinter => 'Default barcode label printer';

  @override
  String get printersNote =>
      'Choose default Windows printers, thermal width, Save & Print format, and A4 label dimensions.';

  @override
  String get languageDescription =>
      'Choose the display language for AXIAL screens.';

  @override
  String get setupTitle => 'Initial Store Setup';

  @override
  String get setupStepCompany => 'Company Details';

  @override
  String get setupStepTaxAndRules => 'Tax Rates & Rules';

  @override
  String get setupStepNumberingAndLang => 'Numbering & Language';

  @override
  String setupStepCounter(String current, String total) {
    return 'Step $current of $total';
  }

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get finish => 'Finish';

  @override
  String get finishLater => 'Finish Later';

  @override
  String get brandingTitle => 'Branding (Owner Only)';

  @override
  String get brandingAppName => 'Application name';

  @override
  String get brandingAppLogo => 'Application logo';

  @override
  String get brandingNote =>
      'Displayed on the login screen and top bar across this installation.';

  @override
  String get errDuplicateItemCode => 'This item code is already used.';

  @override
  String get errPriceTooHigh => 'Price cannot exceed 1,00,00,000.00.';

  @override
  String get errQtyTooHigh => 'Quantity cannot exceed 9,999,999.999.';

  @override
  String get errNoteRequired => 'A note is required.';

  @override
  String get errWalkInProtected =>
      'Walk-in Customer cannot be disabled or renamed.';

  @override
  String get errInvalidUnit => 'Select a valid unit.';

  @override
  String get errItemNotFound => 'Item not found.';

  @override
  String get errPartyNotFound => 'Party not found.';

  @override
  String get errBarcodeTooLong => 'Barcode must be 1 to 40 characters.';

  @override
  String get errPriceNegative => 'Price cannot be negative.';

  @override
  String get errInvalidItemCode => 'Item code must be at most 30 characters.';

  @override
  String get errAmountTooHigh => 'Amount exceeds the maximum allowed limit.';

  @override
  String get errTooManyLines => 'At most 200 items can be added to a document.';

  @override
  String get errPartyNotCustomer => 'Selected party is not a customer.';

  @override
  String get errInvalidPaymentMode => 'Select a valid payment mode.';

  @override
  String get errNotesTooLong => 'Notes must be at most 500 characters.';

  @override
  String get errReasonRequired => 'A reason (1 to 200 characters) is required.';

  @override
  String get errDateOtherYear =>
      'Edited document date must be in the same financial year.';

  @override
  String get errInvoiceNotFound => 'Invoice not found.';

  @override
  String get addItem => 'Add Item';

  @override
  String get editItem => 'Edit Item';

  @override
  String get saveAndAddAnother => 'Save & Add Another';

  @override
  String get searchItemsHint => 'Search items by name, code, or barcode...';

  @override
  String get lowStockOnly => 'Low stock';

  @override
  String get showInactive => 'Show inactive';

  @override
  String get lowStockBadge => 'Low';

  @override
  String get noItemsFound => 'No items found.';

  @override
  String get itemCode => 'Item code (optional)';

  @override
  String get barcode => 'Barcode (leave blank for AX...)';

  @override
  String get generate => 'Generate';

  @override
  String get hsnCode => 'HSN code';

  @override
  String get unitLabel => 'Unit';

  @override
  String get purchasePrice => 'Purchase price';

  @override
  String get sellingPrice => 'Selling price';

  @override
  String get mrpLabel => 'MRP';

  @override
  String get taxRateLabel => 'Tax rate';

  @override
  String get openingStock => 'Opening stock';

  @override
  String get reorderLevel => 'Reorder level';

  @override
  String get stockLabel => 'Stock';

  @override
  String get adjustStock => 'Adjust Stock';

  @override
  String get stockHistory => 'Stock History';

  @override
  String get currentStock => 'Current stock';

  @override
  String get newStock => 'New stock';

  @override
  String get noteLabel => 'Note';

  @override
  String get stockIn => 'In';

  @override
  String get stockOut => 'Out';

  @override
  String get balanceLabel => 'Balance';

  @override
  String get moveTypeLabel => 'Type';

  @override
  String get noMovementsFound => 'No stock movements found.';

  @override
  String get customersTab => 'Customers';

  @override
  String get suppliersTab => 'Suppliers';

  @override
  String get addParty => 'Add Party';

  @override
  String get editParty => 'Edit Party';

  @override
  String get partyType => 'Party type';

  @override
  String get partyCustomer => 'Customer';

  @override
  String get partySupplier => 'Supplier';

  @override
  String get partyBoth => 'Both';

  @override
  String get searchPartiesHint => 'Search by name or phone...';

  @override
  String get noPartiesFound => 'No parties found.';

  @override
  String get duplicatePhoneTitle => 'Duplicate Phone Number';

  @override
  String duplicatePhoneBody(String names) {
    return 'An active party with this phone number already exists ($names). Save anyway?';
  }

  @override
  String get saveAnyway => 'Save Anyway';

  @override
  String get salesOpenSetup => 'Open Setup';

  @override
  String get salesInvoiceNumber => 'Invoice No.';

  @override
  String get salesCustomer => 'Customer';

  @override
  String get salesSearchCustomerHint => 'Search customer by name or phone...';

  @override
  String get salesAddCustomerTooltip => 'Add customer';

  @override
  String get salesSearchItemHint =>
      'Search item by name, code, or scan barcode...';

  @override
  String get salesGridNo => 'No.';

  @override
  String get salesGridItem => 'Item';

  @override
  String get salesGridHsn => 'HSN';

  @override
  String get salesGridQty => 'Qty';

  @override
  String get salesGridUnit => 'Unit';

  @override
  String get salesGridRate => 'Rate';

  @override
  String get salesGridDiscount => 'Discount';

  @override
  String get salesGridTax => 'Tax %';

  @override
  String get salesGridAmount => 'Amount';

  @override
  String get salesRemoveLineTooltip => 'Remove line';

  @override
  String get salesNoLinesHint => 'Search or scan an item to add lines.';

  @override
  String get salesSubtotal => 'Subtotal';

  @override
  String get salesDiscountTotal => 'Discount';

  @override
  String get salesTaxableTotal => 'Taxable Value';

  @override
  String get salesCgst => 'CGST';

  @override
  String get salesSgst => 'SGST';

  @override
  String get salesIgst => 'IGST';

  @override
  String get salesRoundOff => 'Round Off';

  @override
  String get salesGrandTotal => 'Grand Total';

  @override
  String get salesPaymentMode => 'Payment Mode';

  @override
  String get salesPayCash => 'Cash';

  @override
  String get salesPayUpi => 'UPI';

  @override
  String get salesPayCard => 'Card';

  @override
  String get salesPayCredit => 'Credit';

  @override
  String get salesNotesLabel => 'Notes (optional)';

  @override
  String get salesSaveBtn => 'Save (F5)';

  @override
  String get salesSaveAndPrintBtn => 'Save & Print (F8)';

  @override
  String get salesPrintLaterTooltip =>
      'Save invoice and print immediately (F8)';

  @override
  String get salesClearBtn => 'Clear';

  @override
  String get salesClearTitle => 'Clear Invoice?';

  @override
  String get salesClearConfirm =>
      'Discard the current invoice lines and start over?';

  @override
  String get salesClockWarningTitle => 'Clock Warning';

  @override
  String get salesClockWarningConfirm =>
      'The computer date is earlier than the latest saved invoice. Save anyway?';

  @override
  String salesSavedWithNo(String number) {
    return 'Saved $number.';
  }

  @override
  String salesEditingTitle(String number) {
    return 'Edit Invoice $number';
  }

  @override
  String get salesStatusAll => 'All';

  @override
  String get salesStatusCancelled => 'Cancelled';

  @override
  String get salesFromDate => 'From';

  @override
  String get salesToDate => 'To';

  @override
  String get salesListSearchHint => 'Search invoice number or customer...';

  @override
  String get salesViewAction => 'View';

  @override
  String get salesPrintAction => 'Print';

  @override
  String get salesCancelInvoiceTitle => 'Cancel Invoice';

  @override
  String get salesCancelReasonLabel => 'Cancellation reason';

  @override
  String get salesCancelInvoiceConfirm => 'Cancel Invoice';

  @override
  String get salesCancelledDone => 'Invoice cancelled.';

  @override
  String get salesDetailTitle => 'Invoice Details';

  @override
  String get salesNoInvoicesFound => 'No invoices found.';

  @override
  String salesListFooterCount(String count) {
    return '$count invoices';
  }

  @override
  String salesListActiveTotal(String amount) {
    return 'Active total: $amount';
  }

  @override
  String get salesListLatest200 => 'Showing the latest 200';

  @override
  String salesStockLineHint(String qty) {
    return 'Stock: $qty';
  }

  @override
  String salesStateBadge(String state) {
    return 'State: $state';
  }

  @override
  String get errPartyNotSupplier => 'Selected party is not a supplier.';

  @override
  String get errSupplierInvoiceRequired =>
      'Supplier invoice number (1 to 30 characters) is required.';

  @override
  String errEditStockSold(String item) {
    return 'Cannot save: stock of $item would go below zero.';
  }

  @override
  String get purchasesTitle => 'Purchases';

  @override
  String get purchasesNewTitle => 'New Purchase';

  @override
  String get purchasesNewBtn => 'New Purchase';

  @override
  String purchasesEditingTitle(String number) {
    return 'Edit Purchase $number';
  }

  @override
  String get purchasesEntryNoLabel => 'Entry No';

  @override
  String get purchasesSupplierLabel => 'Supplier';

  @override
  String get purchasesSupplierHint => 'Search supplier by name or phone...';

  @override
  String get purchasesAddSupplier => 'Add Supplier';

  @override
  String get purchasesSupplierInvNoLabel => 'Supplier Invoice No';

  @override
  String get purchasesSupplierInvNoHint => 'e.g. INV-2026-042';

  @override
  String get purchasesItemSearchHint =>
      'Scan barcode or search item by name / code...';

  @override
  String get purchasesCostRateColumn => 'Cost rate';

  @override
  String purchasesCostLineHint(String amount) {
    return 'Cost: $amount';
  }

  @override
  String get purchasesUpdateItemPrices => 'Update item purchase prices';

  @override
  String get purchasesUpdateItemPricesEditNote =>
      'Item purchase prices are unchanged when editing.';

  @override
  String get purchasesDuplicateSupplierInvTitle => 'Duplicate Supplier Invoice';

  @override
  String purchasesDuplicateSupplierInvConfirm(String number, String supplier) {
    return 'Supplier invoice $number was already entered for $supplier. Save anyway?';
  }

  @override
  String get purchasesClearTitle => 'Clear Purchase?';

  @override
  String get purchasesClearConfirm =>
      'Discard the current purchase lines and start over?';

  @override
  String get purchasesClockWarningConfirm =>
      'The computer date is earlier than the latest saved purchase. Save anyway?';

  @override
  String get purchasesListSearchHint =>
      'Search entry no, supplier, or supplier invoice no...';

  @override
  String get purchasesCancelTitle => 'Cancel Purchase';

  @override
  String get purchasesCancelConfirm => 'Cancel Purchase';

  @override
  String get purchasesCancelledDone => 'Purchase cancelled.';

  @override
  String get purchasesDetailTitle => 'Purchase Details';

  @override
  String get purchasesNoPurchasesFound => 'No purchases found.';

  @override
  String purchasesListFooterCount(String count) {
    return '$count purchases';
  }

  @override
  String get purchasesSupplierNotFound => 'No matching supplier found';

  @override
  String get errInvalidDateRange =>
      'Choose a valid start and end date where start is not after end.';

  @override
  String get errExportFailed =>
      'Could not save the file. Check folder permissions and try again.';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsSalesRegister => 'Sales Register';

  @override
  String get reportsPurchaseRegister => 'Purchase Register';

  @override
  String get reportsGstSummary => 'GST Summary';

  @override
  String get reportsHsnSummary => 'HSN Summary';

  @override
  String get reportsSalesRegisterDesc =>
      'Active sales invoices with customer GSTIN and tax breakup.';

  @override
  String get reportsPurchaseRegisterDesc =>
      'Active purchase entries with supplier bill numbers and input GST.';

  @override
  String get reportsGstSummaryDesc =>
      'Output tax vs input tax comparison across CGST, SGST, and IGST.';

  @override
  String get reportsHsnSummaryDesc =>
      'Sales quantities, taxable totals, and GST grouped by HSN and rate.';

  @override
  String get reportsColDate => 'Date';

  @override
  String get reportsColInvoiceNo => 'Invoice no';

  @override
  String get reportsColEntryNo => 'Entry no';

  @override
  String get reportsColCustomer => 'Customer';

  @override
  String get reportsColSupplier => 'Supplier';

  @override
  String get reportsColSupplierInvNo => 'Supplier invoice no';

  @override
  String get reportsColGstin => 'GSTIN';

  @override
  String get reportsColTaxable => 'Taxable';

  @override
  String get reportsColCgst => 'CGST';

  @override
  String get reportsColSgst => 'SGST';

  @override
  String get reportsColIgst => 'IGST';

  @override
  String get reportsColTotal => 'Total';

  @override
  String get reportsColHead => 'Head';

  @override
  String get reportsColOutputTax => 'Output tax';

  @override
  String get reportsColInputTax => 'Input tax';

  @override
  String get reportsColNet => 'Net';

  @override
  String get reportsColHsn => 'HSN';

  @override
  String get reportsColItems => 'Items';

  @override
  String get reportsColUnit => 'Unit';

  @override
  String get reportsColTotalQty => 'Total qty';

  @override
  String get reportsColTaxRate => 'Tax rate';

  @override
  String get reportsColTotalTax => 'Total tax';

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
