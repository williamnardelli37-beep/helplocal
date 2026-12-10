import '../../core/utils/price_rank.dart';
import '../map/application/map_limits.dart';
import 'package:brasil_fields/brasil_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../core/layout/content_width.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/map_preview.dart';
import '../../core/widgets/market_summary_card.dart';
import '../../core/widgets/price_tag.dart';
import '../../core/widgets/product_tile.dart';
import '../../core/widgets/quantity_stepper.dart';
import '../../core/widgets/result_card.dart';
import '../../core/widgets/scanner_frame.dart';

/// Galeria do design system — ecrã interno para a equipa validar tokens
/// e componentes com dados de exemplo. Não faz parte da navegação final.
class DsGalleryScreen extends StatefulWidget {
  const DsGalleryScreen({super.key});

  @override
  State<DsGalleryScreen> createState() => _DsGalleryScreenState();
}

class _DsGalleryScreenState extends State<DsGalleryScreen> {
  int _qty = 1;
  int _productQty = 1;
  int _cartQty = 3;
  bool _cartSelected = true;
  int _chip = 0;
  int _nav = 0;

  // Caxias do Sul (RS) — cenário dos mockups da v1.
  static const _center = MapLimits.fallbackCenter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Design System')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _nav,
        onDestinationSelected: (i) => setState(() => _nav = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Início'),
          NavigationDestination(
              icon: Icon(Icons.place_outlined),
              selectedIcon: Icon(Icons.place_rounded),
              label: 'Locais'),
          NavigationDestination(
              icon: Icon(Icons.search_rounded), label: 'Pesquisar'),
          NavigationDestination(
              icon: Badge(
                  label: Text('39'), child: Icon(Icons.shopping_cart_outlined)),
              selectedIcon: Badge(
                  label: Text('39'), child: Icon(Icons.shopping_cart_rounded)),
              label: 'Compras'),
          NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications_rounded),
              label: 'Alertas'),
        ],
      ),
      body: ListView(
        padding: contentPadding(
          context,
          top: AppSpacing.screen,
          bottom: AppSpacing.screen,
        ),
        children: [
          _section('Tipografia'),
          Text('Compare e economize', style: AppTypography.display),
          const SizedBox(height: AppSpacing.sm),
          Text('Headline — Sora 22', style: AppTypography.headline),
          const SizedBox(height: AppSpacing.sm),
          Text('Title — Sora 17', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Body — Manrope 15. O utilizador pesquisa produtos, '
            'compara preços entre mercados e monta o carrinho.',
            style: AppTypography.body,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Caption — Manrope 13', style: AppTypography.caption),

          _section('Cores da marca'),
          Row(
            children: const [
              _Swatch('Teal', AppColors.teal),
              _Swatch('Teal escuro', AppColors.tealDark),
              _Swatch('Laranja', AppColors.orange),
              _Swatch('Tinta', AppColors.ink),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: const [
              _Swatch('Melhor preço', AppColors.priceBest),
              _Swatch('Preço alto', AppColors.priceHigh),
              _Swatch('Aviso', AppColors.warning),
              _Swatch('Fundo', AppColors.background, border: true),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),
          Row(
            children: const [
              _Swatch('Teal forte', AppColors.tealStrong),
              _Swatch('Teal fundo', AppColors.tealDeep),
              _Swatch('Laranja forte', AppColors.orangeStrong),
              _Swatch('Cinzento', AppColors.grey),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: const [
              _Swatch('Laranja escuro', AppColors.orangeDark),
              _Swatch('Laranja fundo', AppColors.orangeDeep),
              _Swatch('Aviso escuro', AppColors.warningDark),
              _Swatch('Cinzento claro', AppColors.greyLight),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: const [
              _Swatch('Teal suave', AppColors.tealSoft),
              _Swatch('Laranja suave', AppColors.orangeSoft),
              _Swatch('Aviso suave', AppColors.warningSoft),
              _Swatch('Contorno', AppColors.outline),
            ],
          ),

          _section('Gradientes dos banners'),
          Row(
            children: const [
              _Swatch('Ofertas', null, gradient: AppGradients.promo),
              _Swatch('Teal', null, gradient: AppGradients.teal),
              _Swatch('Escuro', null, gradient: AppGradients.ink),
              _Swatch('Recompensas', null, gradient: AppGradients.rewards),
            ],
          ),

          _section('Tons (iniciais e atalhos)'),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (label, tint) in const [
                ('Produtos', AppTints.grocery),
                ('Combustível', AppTints.fuel),
                ('A', AppTints.rose),
                ('B', AppTints.olive),
                ('C', AppTints.purple),
                ('D', AppTints.magenta),
              ])
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: tint.background,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(label,
                      style: AppTypography.bodyStrong
                          .copyWith(color: tint.foreground)),
                ),
            ],
          ),

          _section('Botões'),
          const AppButton(label: 'COMPARAR', onPressed: _noop),
          const SizedBox(height: AppSpacing.md),
          const AppButton(
              label: 'ADICIONAR',
              variant: AppButtonVariant.brand,
              onPressed: _noop),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: const [
              Expanded(
                child: AppButton(
                    label: 'Checklist',
                    icon: Icons.checklist_rounded,
                    variant: AppButtonVariant.tonal,
                    onPressed: _noop),
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                    label: 'Partilhar',
                    icon: Icons.share_rounded,
                    variant: AppButtonVariant.outline,
                    onPressed: _noop),
              ),
            ],
          ),

          _section('Formulário com máscaras (brasil_fields)'),
          AppTextField(
            hint: 'CPF — 000.000.000-00',
            icon: Icons.badge_outlined,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              CpfInputFormatter(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            hint: 'WhatsApp — (00) 00000-0000',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              TelefoneInputFormatter(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            hint: 'Data de nascimento — 00/00/0000',
            icon: Icons.calendar_today_outlined,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              DataInputFormatter(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const AppTextField(
            hint: 'Senha',
            icon: Icons.lock_outline_rounded,
            obscureText: true,
          ),

          _section('Pesquisa'),
          AppSearchBar(hint: 'Feijão preto 1kg', onScanTap: _noop),

          _section('Chips de categoria'),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _fuels.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(_fuels[i]),
                selected: _chip == i,
                onSelected: (_) => setState(() => _chip = i),
              ),
            ),
          ),

          _section('Preços e quantidade'),
          Row(
            children: [
              const PriceTag(
                  value: 'R\$ 5,29', unit: '/L', rank: PriceRank.best),
              const SizedBox(width: AppSpacing.sm),
              const PriceTag(
                  value: 'R\$ 5,71', unit: '/L', delta: '+R\$ 0,42'),

              const SizedBox(width: AppSpacing.sm),
              const DiscountBadge(label: '-5%'),
              const Spacer(),
              QuantityStepper(
                value: _qty,
                onChanged: (v) => setState(() => _qty = v),
              ),
            ],
          ),

          _section('Item de produto (pesquisa)'),
          ProductTile(
            name: 'Feijão preto tipo 1 Camil 1kg',
            quantity: _productQty,
            onQuantityChanged: (v) => setState(() => _productQty = v),
            onAdd: _noop,
          ),

          _section('Item do carrinho (deslizar p/ apagar)'),
          CartItemTile(
            name: 'Leite integral Italac 1 litro',
            quantity: _cartQty,
            selected: _cartSelected,
            onSelectedChanged: (v) => setState(() => _cartSelected = v),
            onQuantityChanged: (v) => setState(() => _cartQty = v),
            onDelete: _noop,
          ),

          _section('Resultado de comparação'),
          ResultCard(
            name: 'Companhia Zaffari & Bourbon',
            distance: '± 6,4 km',
            price: 'R\$ 394,80',
            rank: PriceRank.best,
            onTap: _noop,
          ),
          const SizedBox(height: AppSpacing.md),
          ResultCard(
            name: 'Hipermercados Carrefour',
            distance: '± 1,2 km',
            price: 'R\$ 412,15',
            priceDelta: '+R\$ 17,35',
            onTap: _noop,
          ),
          const SizedBox(height: AppSpacing.md),
          ResultCard(
            name: 'Supermercados Andreazza',
            distance: '± 3,0 km',
            price: 'R\$ 431,90',
            priceDelta: '+R\$ 37,10',
            onTap: _noop,
          ),

          _section('Resumo do estabelecimento'),
          MarketSummaryCard(
            name: 'Sim rede de postos LTDA.',
            address: 'Rodovia BR 116, km 145 - São Ciro, Caxias do Sul - RS',
            hours: 'Segunda a sábado: 6h–00h · Domingos: 7h–21h',
            rating: 4.5,
            ratingCount: 132,
            pricesFreshnessText: 'Preços atualizados há 2 h',
            onCall: _noop,
            onDirections: _noop,
            onShare: _noop,
          ),

          _section('Leitor de código de barras'),
          const ScannerFrame(),

          _section('Mapa — mercados e localização'),
          MarketMap(
            center: _center,
            userLocation: _center,
            interactive: false,
            markets: [
              MapMarket(
                  name: 'Zaffari',
                  point: LatLng(-29.160, -51.190),
                  best: true),
              MapMarket(name: 'Carrefour', point: LatLng(-29.175, -51.165)),
              MapMarket(name: 'Multi', point: LatLng(-29.180, -51.195)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pins de tinta com inicial; o mais barato fica verde. '
            'Localização do utilizador em teal pulsante.',
            style: AppTypography.caption,
          ),
          const SizedBox(height: AppSpacing.xxxl),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(
            top: AppSpacing.xxxl, bottom: AppSpacing.lg),
        child: Text(title.toUpperCase(),
            style: AppTypography.label
                .copyWith(color: AppColors.grey, letterSpacing: 1)),
      );

  static void _noop() {}

  static const _fuels = [
    'Gasolina comum',
    'Aditivada',
    'Diesel',
    'GNV',
    'Etanol',
  ];
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.label, this.color,
      {this.border = false, this.gradient});

  final String label;
  final Color? color;
  final bool border;

  /// Em vez de [color]: as duas cores de um `AppGradients`.
  final List<Color>? gradient;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 56,
              decoration: BoxDecoration(
                color: color,
                gradient: gradient == null
                    ? null
                    : LinearGradient(colors: gradient!),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: border ? Border.all(color: AppColors.outline) : null,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(label,
                style: AppTypography.caption.copyWith(fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
