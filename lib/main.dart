import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const RanaApp());

class RanaApp extends StatelessWidget {
  const RanaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'RANA TRADERS',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF146C5A)), useMaterial3: true),
    home: const RanaHome(),
  );
}

class RanaHome extends StatefulWidget {
  const RanaHome({super.key});
  @override
  State<RanaHome> createState() => _RanaHomeState();
}

class _RanaHomeState extends State<RanaHome> {
  int tab = 0;
  bool urdu = false, loading = true;
  late SharedPreferences prefs;
  List<Map<String,dynamic>> parties = [], items = [], entries = [];
  String tr(String a, String b) => urdu ? b : a;
  String cash(int n) => 'Rs ' + n.toString();
  int total(String type) => entries.where((e) => e['type'] == type).fold(0, (s,e) => s + (e['amount'] as int));

  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    prefs = await SharedPreferences.getInstance();
    parties = (jsonDecode(prefs.getString('parties') ?? '[]') as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    items = (jsonDecode(prefs.getString('items') ?? '[]') as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    entries = (jsonDecode(prefs.getString('entries') ?? '[]') as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    if (mounted) setState(()=>loading=false);
  }
  Future<void> save() async {
    await prefs.setString('parties',jsonEncode(parties));
    await prefs.setString('items',jsonEncode(items));
    await prefs.setString('entries',jsonEncode(entries));
    if (mounted) setState((){});
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
    child: Scaffold(
      appBar: AppBar(title: const Text('RANA TRADERS',style:TextStyle(fontWeight:FontWeight.bold)),actions:[
        IconButton(onPressed:()=>setState(()=>urdu=!urdu),icon:const Icon(Icons.translate)),
        IconButton(onPressed:load,icon:const Icon(Icons.refresh)),
      ]),
      body: loading ? const Center(child:CircularProgressIndicator()) : IndexedStack(index:tab,children:[dashboard(),partyPage(),itemPage(),entryPage(),reportPage()]),
      bottomNavigationBar: NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:[
        NavigationDestination(icon:const Icon(Icons.dashboard),label:tr('Home','ہوم')),
        NavigationDestination(icon:const Icon(Icons.people),label:tr('Parties','کھاتے')),
        NavigationDestination(icon:const Icon(Icons.inventory),label:tr('Items','آئٹمز')),
        NavigationDestination(icon:const Icon(Icons.receipt_long),label:tr('Entries','انٹریز')),
        NavigationDestination(icon:const Icon(Icons.bar_chart),label:tr('Reports','رپورٹس')),
      ]),
      floatingActionButton: tab==1||tab==2||tab==3 ? FloatingActionButton.extended(onPressed:tab==1?addParty:tab==2?addItem:addEntry,icon:const Icon(Icons.add),label:Text(tr('Add New','نیا شامل کریں'))) : null,
    ),
  );

  Widget dashboard()=>ListView(padding:const EdgeInsets.all(16),children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:Theme.of(context).colorScheme.primary,borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(tr('Business overview','کاروبار کا خلاصہ'),style:const TextStyle(color:Colors.white70)),
      const SizedBox(height:8),Text(cash(total('Sale')),style:const TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.bold)),
      Text(tr('Total recorded sales','کل درج شدہ سیل'),style:const TextStyle(color:Colors.white70)),
    ])),
    const SizedBox(height:14),
    GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:1.6,children:[
      metric(tr('Purchases','خریداری'),cash(total('Purchase')),Icons.shopping_bag),
      metric(tr('Receipts','وصولی'),cash(total('Receipt')),Icons.call_received),
      metric(tr('Payments','ادائیگی'),cash(total('Payment')),Icons.call_made),
      metric(tr('Parties / Items','کھاتے / آئٹمز'),parties.length.toString()+' / '+items.length.toString(),Icons.category),
    ]),
    const SizedBox(height:16),Text(tr('Recent entries','حالیہ انٹریز'),style:Theme.of(context).textTheme.titleLarge),
    ...entries.reversed.take(5).map((e)=>ListTile(title:Text(e['type']+' • '+e['party']),subtitle:Text(e['date']),trailing:Text(cash(e['amount'])))),
    if(entries.isEmpty) Text(tr('No entries yet. Use + to add your first transaction.','ابھی کوئی انٹری نہیں۔ + دبا کر پہلی انٹری شامل کریں۔')),
  ]);
  Widget metric(String a,String b,IconData i)=>Card(elevation:0,child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceAround,children:[Icon(i),Text(b,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),Text(a)])));

  Widget partyPage()=>ListView(padding:const EdgeInsets.all(12),children:[
    Text(tr('Customers and suppliers','کسٹمر اور سپلائر'),style:Theme.of(context).textTheme.titleLarge),
    ...parties.map((p)=>Card(elevation:0,child:ListTile(leading:const Icon(Icons.person),title:Text(p['name']),subtitle:Text(p['kind']+' • '+p['phone']),trailing:Text(cash(p['balance']))))),
    if(parties.isEmpty) Text(tr('No parties added','ابھی کوئی کھاتہ شامل نہیں')),
  ]);
  Widget itemPage()=>ListView(padding:const EdgeInsets.all(12),children:[
    Text(tr('Inventory / Items','اسٹاک / آئٹمز'),style:Theme.of(context).textTheme.titleLarge),
    ...items.map((p)=>Card(elevation:0,child:ListTile(leading:const Icon(Icons.inventory_2),title:Text(p['name']),subtitle:Text(cash(p['price'])+' • '+p['unit']),trailing:Text(p['qty'].toString()+' '+tr('in stock','اسٹاک'))))),
    if(items.isEmpty) Text(tr('No items added','ابھی کوئی آئٹم شامل نہیں')),
  ]);
  Widget entryPage()=>ListView(padding:const EdgeInsets.all(12),children:[
    Text(tr('Business transactions','کاروباری لین دین'),style:Theme.of(context).textTheme.titleLarge),
    ...entries.reversed.map((e)=>Card(elevation:0,child:ListTile(leading:const Icon(Icons.receipt_long),title:Text(e['type']+' • '+e['party']),subtitle:Text(e['date']+' • '+e['note']),trailing:Text(cash(e['amount']))))),
    if(entries.isEmpty) Text(tr('No transactions recorded','ابھی کوئی لین دین درج نہیں')),
  ]);
  Widget reportPage()=>ListView(padding:const EdgeInsets.all(16),children:[
    Text(tr('Summary reports','خلاصہ رپورٹس'),style:Theme.of(context).textTheme.headlineSmall),
    report('Total sales','کل سیل',total('Sale')),report('Total purchases','کل خریداری',total('Purchase')),
    report('Cash received','وصول شدہ رقم',total('Receipt')),report('Cash paid','ادا شدہ رقم',total('Payment')),
    report('Net cash movement','خالص کیش تبدیلی',total('Receipt')-total('Payment')),
    const SizedBox(height:16),Text(tr('Saved locally on this device. Optional cloud sync will be added separately.','ڈیٹا اس ڈیوائس میں محفوظ ہے۔ اختیاری کلاؤڈ سنک بعد میں شامل ہوگی۔')),
  ]);
  Widget report(String a,String b,int n)=>Card(elevation:0,child:ListTile(title:Text(tr(a,b)),trailing:Text(cash(n),style:const TextStyle(fontWeight:FontWeight.bold))));

  Future<void> addParty() async {
    final name=TextEditingController(),phone=TextEditingController(); String kind='Customer';
    final ok=await showDialog<bool>(context:context,builder:(c)=>StatefulBuilder(builder:(c,sd)=>AlertDialog(title:Text(tr('New party','نیا کھاتہ')),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:name,decoration:InputDecoration(labelText:tr('Name','نام'))),
      TextField(controller:phone,decoration:InputDecoration(labelText:tr('Phone','فون'))),
      DropdownButtonFormField<String>(value:kind,items:['Customer','Supplier'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>sd(()=>kind=v??'Customer')),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('Cancel','منسوخ'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('Save','محفوظ کریں')))])));
    if(ok==true&&name.text.trim().isNotEmpty){parties.add({'name':name.text.trim(),'phone':phone.text.trim(),'kind':kind,'balance':0});await save();}
  }
  Future<void> addItem() async {
    final name=TextEditingController(),price=TextEditingController(text:'0'),qty=TextEditingController(text:'0'),unit=TextEditingController(text:'pcs');
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(tr('New item','نیا آئٹم')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:name,decoration:InputDecoration(labelText:tr('Item name','آئٹم کا نام'))),
      TextField(controller:price,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('Sale price PKR','فروخت قیمت'))),
      TextField(controller:qty,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('Opening quantity','ابتدائی مقدار'))),
      TextField(controller:unit,decoration:InputDecoration(labelText:tr('Unit','یونٹ'))),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('Cancel','منسوخ'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('Save','محفوظ کریں')))]));
    if(ok==true&&name.text.trim().isNotEmpty){items.add({'name':name.text.trim(),'price':int.tryParse(price.text)??0,'qty':int.tryParse(qty.text)??0,'unit':unit.text.trim()});await save();}
  }
  Future<void> addEntry() async {
    final amount=TextEditingController(),note=TextEditingController(); String type='Sale'; String party=parties.isEmpty?'Cash':parties.first['name'];
    final options=parties.map((p)=>p['name'] as String).toSet().toList(); if(!options.contains('Cash')) options.add('Cash');
    final ok=await showDialog<bool>(context:context,builder:(c)=>StatefulBuilder(builder:(c,sd)=>AlertDialog(title:Text(tr('New transaction','نیا لین دین')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<String>(value:type,items:['Sale','Purchase','Receipt','Payment'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>sd(()=>type=v??'Sale')),
      DropdownButtonFormField<String>(value:party,items:options.map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>sd(()=>party=v??'Cash')),
      TextField(controller:amount,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('Amount PKR','رقم روپے'))),
      TextField(controller:note,decoration:InputDecoration(labelText:tr('Description','تفصیل'))),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('Cancel','منسوخ'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('Save','محفوظ کریں')))])));
    final n=int.tryParse(amount.text);
    if(ok==true&&n!=null&&n>0){entries.add({'type':type,'party':party,'amount':n,'note':note.text.trim(),'date':DateTime.now().toIso8601String().substring(0,16)});await save();}
  }
}
