
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const TransitApp());

class TransitApp extends StatelessWidget {
  const TransitApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'مواصلات مصر',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar', 'EG'), // يقلب الواجهة من اليمين للشمال
        supportedLocales: const [Locale('ar', 'EG')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const HomePage(),
      );
}

// ===== بيانات المترو =====
List<String> _split(String s) => s.split('،').map((e) => e.trim()).toList();

const _trunk3 =
    'عدلي منصور، الهايكستب، عمر بن الخطاب، قباء، هشام بركات، النزهة، نادي الشمس، ألف مسكن، هليوبوليس، هارون، الأهرام، كلية البنات، الاستاد، أرض المعارض، العباسية، عبده باشا، الجيش، باب الشعرية، العتبة، جمال عبد الناصر، ماسبيرو، صفاء حجازي، الكيت كات';

final Map<String, List<String>> lines = {
  'الخط الأول': _split(
      'المرج الجديدة، المرج، عزبة النخل، عين شمس، المطرية، حلمية الزيتون، حدائق الزيتون، سراي القبة، حمامات القبة، كوبري القبة، منشية الصدر، الدمرداش، غمرة، الشهداء، عرابي، جمال عبد الناصر، السادات، سعد زغلول، السيدة زينب، الملك الصالح، مار جرجس، الزهراء، دار السلام، حدائق المعادي، المعادي، ثكنات المعادي، طرة البلد، كوتسيكا، طرة الأسمنت، المعصرة، حدائق حلوان، وادي حوف، جامعة حلوان، عين حلوان، حلوان'),
  'الخط الثاني': _split(
      'شبرا الخيمة، كلية الزراعة، المظلات، الخلفاوي، سانت تريزا، روض الفرج، مسرة، الشهداء، العتبة، محمد نجيب، السادات، الأوبرا، الدقي، البحوث، جامعة القاهرة، فيصل، الجيزة، أم المصريين، ساقية مكي، المنيب'),
  'الخط الثالث (محور روض الفرج)': _split(
      '$_trunk3، السودان، إمبابة، البوهي، القومية العربية، الطريق الدائري، محور روض الفرج'),
  'الخط الثالث (جامعة القاهرة)': _split(
      '$_trunk3، التوفيقية، وادي النيل، جامعة الدول العربية، بولاق الدكرور، جامعة القاهرة'),
};

final List<String> stations = lines.values.expand((s) => s).toSet().toList();

// ===== البحث عن أقصر طريق =====
class Step {
  final String station, line;
  Step(this.station, this.line);
}

List<Step>? findRoute(String from, String to) {
  const transferCost = 3; // التبديل بيتحسب كأنه ٣ محطات
  final queue = <(int, List<Step>)>[
    for (final l in lines.entries)
      if (l.value.contains(from)) (0, [Step(from, l.key)])
  ];
  final visited = <String>{};

  while (queue.isNotEmpty) {
    queue.sort((a, b) => a.$1.compareTo(b.$1));
    final (cost, path) = queue.removeAt(0);
    final last = path.last;
    if (last.station == to) return path;
    if (!visited.add('${last.station}|${last.line}')) continue;

    final list = lines[last.line]!;
    final i = list.indexOf(last.station);
    for (final j in [i - 1, i + 1]) {
      if (j >= 0 && j < list.length) {
        queue.add((cost + 1, [...path, Step(list[j], last.line)]));
      }
    }
    for (final l in lines.entries) {
      if (l.key != last.line && l.value.contains(last.station)) {
        queue.add((cost + transferCost, [...path, Step(last.station, l.key)]));
      }
    }
  }
  return null;
}

// تحويل المسار لتعليمات مفهومة
List<String> describe(List<Step> path) {
  final out = <String>[];
  var start = 0;
  for (var i = 1; i <= path.length; i++) {
    if (i == path.length || path[i].line != path[start].line) {
      final count = i - 1 - start;
      if (count > 0) {
        final list = lines[path[start].line]!;
        final forward =
            list.indexOf(path[i - 1].station) > list.indexOf(path[start].station);
        final direction = forward ? list.last : list.first;
        out.add('اركب ${path[start].line} اتجاه $direction\n'
            'من ${path[start].station} إلى ${path[i - 1].station}\n'
            'عدد المحطات: $count');
      }
      start = i;
    }
  }
  return out;
}

// ===== الشاشة الرئيسية =====
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final fromText = TextEditingController();
  final toText = TextEditingController();
  List<String> result = [];
  String message = '';

  void search() {
    FocusScope.of(context).unfocus();
    final from = fromText.text.trim(), to = toText.text.trim();
    setState(() {
      result = [];
      message = '';
      if (from.isEmpty || to.isEmpty) {
        message = 'اكتب مكانك والمكان اللي رايحه';
      } else if (!stations.contains(from) || !stations.contains(to)) {
        message = 'لمسار المترو اختار محطة من الاقتراحات، '
            'أو اضغط زرار خرائط جوجل تحت للعنوان ده';
      } else if (from == to) {
        message = 'إنت بالفعل في نفس المحطة';
      } else {
        result = describe(findRoute(from, to)!);
      }
    });
  }

  // للأتوبيس والقطر وأي عنوان
  Future<void> openMaps() async {
    if (toText.text.trim().isEmpty) {
      setState(() => message = 'اكتب المكان اللي رايحه');
      return;
    }
    final url = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      if (fromText.text.trim().isNotEmpty) 'origin': '${fromText.text}، مصر',
      'destination': '${toText.text}، مصر',
      'travelmode': 'transit',
    });
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) setState(() => message = 'تعذر فتح الخرائط');
  }

  Widget field(String label, TextEditingController c) => Autocomplete<String>(
        optionsBuilder: (v) =>
            stations.where((s) => s.contains(v.text.trim())),
        onSelected: (s) => c.text = s,
        fieldViewBuilder: (context, controller, focus, submit) => TextField(
          controller: controller,
          focusNode: focus,
          onChanged: (v) => c.text = v,
          decoration: InputDecoration(
              labelText: label, border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مواصلات مصر')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            field('إنت فين؟', fromText),
            const SizedBox(height: 12),
            field('رايح فين؟', toText),
            const SizedBox(height: 16),
            FilledButton(onPressed: search, child: const Text('مسار المترو')),
            const SizedBox(height: 8),
            OutlinedButton(
                onPressed: openMaps,
                child: const Text('أتوبيس وقطر (خرائط جوجل)')),
            const SizedBox(height: 16),
            if (message.isNotEmpty) Text(message),
            for (final step in result)
              Card(
                  child: Padding(
                      padding: const EdgeInsets.all(16), child: Text(step))),
          ],
        ),
      );
}
