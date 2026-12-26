import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fullscreen_io.dart' if (dart.library.js_interop) 'fullscreen_web.dart';
import 'theme.dart';

/// Mode paysage : l'appli occupe tout l'écran et range sur les côtés ce qui
/// est en haut et en bas quand le téléphone est debout : menu à gauche, titre
/// et actions de l'écran à droite (choix d'Elodie, 26/12).
abstract final class Land {
  static const railWidth = 84.0;
  static const panelWidth = 172.0;

  /// Téléphone couché (une tablette ou un ordinateur gardent l'autre vue).
  /// Le clavier ouvert ne change pas la taille lue ici.
  static bool of(BuildContext context) {
    final s = MediaQuery.sizeOf(context);
    return s.width > s.height && s.height < 500;
  }

  /// Largeurs occupées à gauche et à droite, pour ce qui flotte par-dessus.
  static (double, double) reserved(
    BuildContext context, {
    required bool shell,
  }) {
    if (!of(context)) return (0, 0);
    final p = MediaQuery.paddingOf(context);
    return (p.left + (shell ? railWidth : 0), p.right + panelWidth);
  }

  /// Deux colonnes en paysage : [children] coupés à [at], ou un sur deux.
  static List<Widget> columns(
    BuildContext context,
    List<Widget> children, {
    int? at,
  }) {
    if (!of(context)) return children;
    // Petit téléphone : une seule colonne, sinon les cartes sont écrasées.
    final (l, r) = reserved(context, shell: true);
    if (MediaQuery.sizeOf(context).width - l - r < 540) return children;
    final a = <Widget>[], b = <Widget>[];
    for (final (i, c) in children.indexed) {
      ((at == null ? i.isEven : i < at) ? a : b).add(c);
    }
    Widget column(List<Widget> l) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: l,
      ),
    );
    // Pendant une rotation, une page cachée sous une autre se dessine encore
    // avec l'ancienne largeur : les colonnes ne descendent pas sous 500.
    return [
      LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          clipBehavior: Clip.none,
          child: SizedBox(
            width: box.maxWidth < 500 ? 500 : box.maxWidth,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [column(a), const SizedBox(width: 12), column(b)],
            ),
          ),
        ),
      ),
    ];
  }
}

/// Passe en plein écran quand le téléphone est couché, et rend les barres du
/// système quand il est redressé.
class LandscapeFullscreen extends StatefulWidget {
  const LandscapeFullscreen({super.key, required this.child});
  final Widget child;

  static const _key = 'paysage:pleinEcran';

  /// Bouton des côtés : le choix est gardé pour la prochaine rotation.
  static void toggle() {
    final on = !Fullscreen.active.value;
    Fullscreen.set(on);
    SharedPreferences.getInstance().then((p) => p.setBool(_key, on)).ignore();
  }

  @override
  State<LandscapeFullscreen> createState() => _LandscapeFullscreenState();
}

class _LandscapeFullscreenState extends State<LandscapeFullscreen> {
  bool? _land;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final land = Land.of(context);
    if (land == _land) return;
    final first = _land == null;
    _land = land;
    if (!Fullscreen.automatic || (first && !land)) return;
    if (land) {
      _enter().ignore();
    } else {
      Fullscreen.set(false);
    }
  }

  Future<void> _enter() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted || _land != true) return;
    if (p.getBool(LandscapeFullscreen._key) ?? true) Fullscreen.set(true);
  }

  @override
  void dispose() {
    if (Fullscreen.automatic) Fullscreen.set(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Scaffold de tous les écrans. Debout : le Scaffold habituel. Couché : la
/// barre du haut, les onglets et les boutons passent dans un panneau latéral.
class KScaffold extends StatefulWidget {
  const KScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.side = const [],
    this.sideAction,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.backgroundColor,
  });
  final AppBar? appBar;
  final Widget body;

  /// Contenu du panneau en paysage ; remplace `appBar.bottom`.
  final List<Widget> side;

  /// Bouton principal du panneau ; remplace celui du bas de l'écran.
  final Widget? sideAction;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;

  @override
  State<KScaffold> createState() => _KScaffoldState();
}

class _KScaffoldState extends State<KScaffold> {
  /// Garde le défilement et les saisies quand on tourne le téléphone.
  final _body = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final body = KeyedSubtree(key: _body, child: widget.body);
    if (!Land.of(context)) {
      return Scaffold(
        appBar: widget.appBar,
        backgroundColor: widget.backgroundColor,
        floatingActionButton: widget.floatingActionButton,
        bottomNavigationBar: widget.bottomNavigationBar,
        body: body,
      );
    }
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      body: LandSide(
        right: true,
        width: Land.panelWidth,
        side: _panel(context),
        child: SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            // L'en-tête n'est plus au-dessus de la liste.
            padding: EdgeInsets.only(top: widget.appBar == null ? 0 : 12),
            child: body,
          ),
        ),
      ),
    );
  }

  Widget _panel(BuildContext context) {
    final bar = widget.appBar;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final fg = bar?.foregroundColor ?? KColors.ink;
    final side = widget.side.isNotEmpty ? widget.side : [?bar?.bottom];
    return Material(
      color: bar?.backgroundColor ?? KColors.card,
      child: SafeArea(
        left: false,
        child: IconTheme.merge(
          data: IconThemeData(color: fg),
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (box.maxHeight - 16).clamp(0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            if (canPop) BackButton(color: fg),
                            const Spacer(),
                            _FullscreenButton(color: fg),
                          ],
                        ),
                        if (bar?.title case final t?)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                            child: DefaultTextStyle.merge(
                              style: TextStyle(
                                fontFamily: KColors.display,
                                fontSize: 17,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                color: fg,
                              ),
                              child: t,
                            ),
                          ),
                        for (final w in side)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: w,
                          ),
                        if (bar?.actions case final a? when a.isNotEmpty)
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: a,
                          ),
                      ],
                    ),
                    if (widget.sideAction != null ||
                        widget.floatingActionButton != null ||
                        widget.bottomNavigationBar != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child:
                            widget.sideAction ??
                            widget.floatingActionButton ??
                            // Les marges prévues pour le bas de l'écran sont
                            // trop larges pour le panneau.
                            MediaQuery.removePadding(
                              context: context,
                              removeBottom: true,
                              removeRight: true,
                              child: widget.bottomNavigationBar!,
                            ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FullscreenButton extends StatelessWidget {
  const _FullscreenButton({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => !Fullscreen.supported
      ? const SizedBox(height: 40)
      : ValueListenableBuilder<bool>(
          valueListenable: Fullscreen.active,
          builder: (context, on, _) => IconButton(
            tooltip: on ? 'Quitter le plein écran' : 'Plein écran',
            onPressed: LandscapeFullscreen.toggle,
            icon: Icon(
              on ? Icons.fullscreen_exit : Icons.fullscreen,
              color: color,
            ),
          ),
        );
}

/// Pose [side] à gauche ou à droite de [child].
class LandSide extends StatelessWidget {
  const LandSide({
    super.key,
    required this.right,
    required this.width,
    required this.side,
    required this.child,
  });
  final bool right;
  final double width;
  final Widget side, child;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final line = BorderSide(color: KColors.line);
    final page = Expanded(
      key: const ValueKey('page'),
      child: MediaQuery.removePadding(
        context: context,
        removeLeft: !right,
        removeRight: right,
        // Même raison que dans Land.columns : jamais plus étroit que 300.
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth < 300 ? 300.0 : box.maxWidth;
            return OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: w,
              maxWidth: w,
              child: child,
            );
          },
        ),
      ),
    );
    final box = SizedBox(
      width: width + (right ? pad.right : pad.left),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            left: right ? line : BorderSide.none,
            right: right ? BorderSide.none : line,
          ),
        ),
        child: side,
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: right ? [page, box] : [box, page],
    );
  }
}

/// Onglets d'un écran, en colonne dans le panneau latéral. [select] nul :
/// suit le DefaultTabController de l'écran.
class SideTabs extends StatelessWidget {
  const SideTabs(this.labels, {super.key, this.index, this.select, this.wrap});
  final List<String> labels;
  final int? index;
  final ValueChanged<int>? select;

  /// Habille un onglet (cible d'une leçon).
  final Widget Function(int i, Widget tab)? wrap;

  @override
  Widget build(BuildContext context) {
    if (select != null) return _list(index ?? 0, select!);
    final c = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => _list(c.index, c.animateTo),
    );
  }

  Widget _list(int current, ValueChanged<int> go) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, l) in labels.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: (wrap ?? (_, w) => w)(
            i,
            Semantics(
              selected: i == current,
              button: true,
              child: Material(
                color: i == current ? KColors.accent : KColors.soft,
                borderRadius: BorderRadius.circular(KColors.radius * 0.6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(KColors.radius * 0.6),
                  onTap: () => go(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    child: Text(
                      l,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: i == current ? Colors.white : KColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Raccourci du panneau latéral.
class SideButton extends StatelessWidget {
  const SideButton(
    this.label, {
    super.key,
    required this.icon,
    required this.onTap,
    this.color,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  /// Fond plein (action principale).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color == null ? KColors.ink : Colors.white;
    return Material(
      color: color ?? KColors.soft,
      borderRadius: BorderRadius.circular(KColors.radius * 0.6),
      child: InkWell(
        borderRadius: BorderRadius.circular(KColors.radius * 0.6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: fg, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    style: TextStyle(fontWeight: FontWeight.w800, color: fg),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
