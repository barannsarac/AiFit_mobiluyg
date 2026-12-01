import 'package:material_ui/material_ui.dart';

/// Uygulamanın Riverpod durumunu tamamen sıfırlamak için kök sarmalayıcı.
/// [restart] çağrılınca [builder]'a yeni bir anahtar verilir; ProviderScope
/// yeniden oluşturulduğu için tüm provider'lar (ve router) sıfırlanır.
/// Çıkışta kullanılır: bir sonraki kullanıcıya eski veri görünmez.
class AppRestartScope extends StatefulWidget {
  const AppRestartScope({super.key, required this.builder});

  final Widget Function(Key scopeKey) builder;

  static void restart(BuildContext context) {
    context.findAncestorStateOfType<_AppRestartScopeState>()?._restart();
  }

  @override
  State<AppRestartScope> createState() => _AppRestartScopeState();
}

class _AppRestartScopeState extends State<AppRestartScope> {
  Key _key = UniqueKey();

  void _restart() => setState(() => _key = UniqueKey());

  @override
  Widget build(BuildContext context) => widget.builder(_key);
}
