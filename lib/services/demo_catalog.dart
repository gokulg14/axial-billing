import 'dart:math';

import '../data/database.dart';
import '../services/item_service.dart';
import '../services/party_service.dart';

const List<String> _kRawItemLines = <String>[
  'A4 Copier Paper Ream|ST01|4802|Pack|21000|27000|29000|1800|15000',
  'Classmate Ruled Notebook 200p|ST02|4820|Nos|4200|6000|6500|1800|25000',
  'Blue Ball Pen Box (10s)|ST03|9608|Box|5500|8000|9000|1800|20000',
  'Black Gel Pen|ST04|9608|Nos|700|1200|1500|1800|30000',
  'HB Pencil Pack (10s)|ST05|9609|Pack|3000|4500|5000|1800|20000',
  'Whiteboard Marker Black|ST06|9608|Nos|2000|3500|4000|1800|15000',
  'Highlighter Marker Set|ST07|9608|Set|6500|9500|11000|1800|10000',
  'Plastic Scale 30cm|ST08|9017|Nos|1000|1800|2000|1800|15000',
  'Sticky Notes 3x3 Pad|ST09|4820|Pack|2200|3500|4000|1800|15000',
  'Box File Lever Arch|ST10|4820|Nos|8500|12500|14000|1800|10000',
  'Stapler No 10|ST11|8472|Nos|4000|6500|7500|1800|10000',
  'Correction Pen 7ml|ST12|3824|Nos|1400|2500|3000|1800|20000',
  'Spiral Drawing Book A3|ST13|4820|Nos|5500|8500|9500|0|10000',
  'Brown Packing Tape 2in|ST14|3919|Nos|2500|4000|4500|1800|20000',
  'മട്ട അരി (Matta Rice)|GR01|1006|Kg|4600|5800|6200|0|25000',
  'പഞ്ചസാര (Sugar)|GR02|1701|Kg|3800|4600|5000|500|25000',
  'വെളിച്ചെണ്ണ 1L (Coconut Oil)|GR03|1513|L|16500|21000|22500|500|15000',
  'തേയില 250g (Tea Powder)|GR04|0902|Pack|7800|10500|11500|500|20000',
  'Toor Dal 1Kg|GR05|0713|Kg|12000|15500|16500|0|15000',
  'Black Pepper Whole 100g|GR06|0904|Pack|6500|9000|9800|500|10000',
  'Turmeric Powder 200g|GR07|0910|Pack|3600|5200|5800|500|15000',
  'Wheat Flour Chakki Atta 1Kg|GR08|1101|Kg|4000|5400|6000|500|20000',
  'Instant Coffee Jar 50g|GR09|2101|Nos|9500|12800|13500|1800|10000',
  'Biscuit Cream Pack 150g|GR10|1905|Pack|2000|3000|3500|1800|25000',
  'Table Salt Iodized 1Kg|GR11|2501|Kg|1400|2200|2500|0|25000',
  'Bath Soap Sandal 100g|GR12|3401|Nos|2800|4000|4500|1800|20000',
  'Dishwash Liquid 500ml|GR13|3402|Nos|7200|9900|11000|1800|15000',
  'Basmati Rice Premium 1Kg|GR14|1006|Kg|9500|13000|14500|500|15000',
  'LED Bulb 9W Cool White|EL01|8539|Nos|5500|8500|9900|1800|20000',
  'USB-C Fast Charging Cable 1m|EL02|8544|Nos|11000|17500|19900|1800|15000',
  '20W Wall USB Adapter|EL03|8504|Nos|28000|42000|49900|1800|10000',
  'AA Alkaline Battery Pack (4s)|EL04|8506|Pack|6000|9500|10500|1800|20000',
  '4-Socket Extension Board 2m|EL05|8536|Nos|18000|26500|29900|1800|10000',
  'Wired Optical Mouse USB|EL06|8471|Nos|16500|25000|29900|1800|10000',
  '64GB USB 3.0 Pen Drive|EL07|8523|Nos|29000|42500|49900|1800|10000',
  '12-Digit Desk Calculator|EL08|8470|Nos|17500|26000|29500|1800|10000',
  'Wired Earphones 3.5mm|EL09|8518|Nos|12000|19900|24900|1800|15000',
  'AAA Remote Battery Pack (4s)|EL10|8506|Pack|5500|9000|10000|1800|20000',
  'HDMI Cable High Speed 1.5m|EL11|8544|Nos|13000|21000|24900|1800|10000',
  '3-Pin Multi Travel Plug|EL12|8536|Nos|9500|14500|16500|1800|15000',
];

/// Sample item definition for demo dataset creation.
class DemoItemSpec {
  DemoItemSpec(String encoded) : _parts = encoded.split('|');

  final List<String> _parts;

  int get taxPercentX100 => int.parse(_parts[7]);

  /// Builds an [ItemInput] resolved against [taxRateId] and [openingStockMilli].
  ItemInput toInput({required int taxRateId, required int openingStockMilli}) {
    return ItemInput(
      name: _parts[0],
      code: _parts[1],
      hsn: _parts[2],
      unit: _parts[3],
      purchasePrice: int.parse(_parts[4]),
      sellingPrice: int.parse(_parts[5]),
      mrp: int.parse(_parts[6]),
      taxRateId: taxRateId,
      openingStockMilli: openingStockMilli,
      reorderLevelMilli: int.parse(_parts[8]),
    );
  }
}

/// 40 realistic shop items across Stationery, Groceries (incl. 4 Malayalam names), and Electronics.
final List<DemoItemSpec> kDemoItems = _kRawItemLines
    .map(DemoItemSpec.new)
    .toList(growable: false);

/// Builds 10 demo customers (6 in [homeState], 4 out-of-state, 4 with valid GSTINs).
List<PartyInput> buildDemoCustomers(String homeState) {
  final List<String> otherStates = <String>[
    '33',
    '29',
    '27',
    '07',
  ].where((String s) => s != homeState).toList();
  String otherAt(int i) => otherStates[i % otherStates.length];

  const List<String> raw = <String>[
    'Ravi General Stores|9847001001|MG Road, Kochi|home|1001|5',
    'Lakshmi Supermarket|9847001002|Thrissur Round|home|1002|4',
    'Anand Enterprises|9847001003|Calicut Beach Road|home||',
    'Sreelekshmi Traders|9847001004|Kollam Main Bazar|home||',
    'Deepak Stationery Mart|9847001005|Kottayam Town|home||',
    'Nirmala Agencies|9847001006|Palakkad Fort Road|home||',
    'Meera Distributors|9847001007|Anna Salai, Chennai|other0|1007|8',
    'Kaveri Office Supplies|9847001008|Indiranagar, Bengaluru|other1|1008|7',
    'Deccan Retail Hub|9847001009|Pune Camp|other2||',
    'Capital Book Depot|9847001010|Connaught Place, Delhi|other3||',
  ];

  return <PartyInput>[
    for (final String row in raw)
      _decodeParty(
        row,
        type: 'customer',
        homeState: homeState,
        otherAt: otherAt,
      ),
  ];
}

/// Builds 5 demo suppliers across local and interstate states.
List<PartyInput> buildDemoSuppliers(String homeState) {
  final String neighbor = homeState == '33' ? '29' : '33';
  String otherAt(int _) => neighbor;
  const List<String> raw = <String>[
    'Kerala Wholesale Depot|9447002001|Ernakulam Market|home|2001|5',
    'Malabar Agro Foods|9447002002|Kozhikode Bypass|home|2002|4',
    'Southern Paper Mills|9447002003|Erode Industrial Estate|other0|2003|3',
    'TechLink Electronics Wholesale|9447002004|SP Road, Bengaluru|other0||',
    'Cochin Spice Packers|9447002005|Mattancherry|home||',
  ];

  return <PartyInput>[
    for (final String row in raw)
      _decodeParty(
        row,
        type: 'supplier',
        homeState: homeState,
        otherAt: otherAt,
      ),
  ];
}

PartyInput _decodeParty(
  String encoded, {
  required String type,
  required String homeState,
  required String Function(int) otherAt,
}) {
  final List<String> p = encoded.split('|');
  final String stTag = p[3];
  final String state = stTag == 'home'
      ? homeState
      : otherAt(int.parse(stTag.substring(5)));
  final String gstSeq = p[4];
  final String letter = type == 'customer' ? 'F' : 'G';
  final String gstin = gstSeq.isEmpty
      ? ''
      : '${state}ABCDE$gstSeq${letter}1Z${p[5]}';
  return PartyInput(
    type: type,
    name: p[0],
    phone: p[1],
    address: p[2],
    stateCode: state,
    gstin: gstin,
  );
}

/// Returns midnight [daysAgo] days before [base].
DateTime demoDayAt(DateTime base, int daysAgo) {
  final DateTime d = base.subtract(Duration(days: daysAgo));
  return DateTime(d.year, d.month, d.day);
}

/// Picks an active item with available demo stock that has not yet been used in the current sale.
ItemRow pickAvailableDemoItem(
  List<ItemRow> items,
  Map<int, int> liveStockMilli,
  Set<int> excluded,
  Random rng,
) {
  final int start = rng.nextInt(items.length);
  for (int offset = 0; offset < items.length; offset++) {
    final ItemRow item = items[(start + offset) % items.length];
    if (!excluded.contains(item.id) && (liveStockMilli[item.id] ?? 0) >= 2000) {
      return item;
    }
  }
  for (final ItemRow item in items) {
    if ((liveStockMilli[item.id] ?? 0) >= 1000) return item;
  }
  return items.first;
}
