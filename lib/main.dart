import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const LojaApp());

class LojaApp extends StatelessWidget {
  const LojaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Loja de Roupas',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF275B4B)),
      scaffoldBackgroundColor: const Color(0xFFF7F7F2),
    ),
    home: const ProdutosPage(),
  );
}

class Produto {
  Produto({this.id, required this.descricao, required this.tamanho, required this.preco});
  final dynamic id;
  final String descricao;
  final String tamanho;
  final double preco;

  factory Produto.fromJson(Map<String, dynamic> json) => Produto(
    id: json['id'],
    descricao: (json['descricao'] ?? '').toString(),
    tamanho: (json['tamanho'] ?? '').toString(),
    preco: double.tryParse((json['preco'] ?? 0).toString()) ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'descricao': descricao,
    'tamanho': tamanho,
    'preco': preco,
  };
}

class ProdutosApi {
  static const customUrl = String.fromEnvironment('API_BASE_URL');
  String get url => customUrl.isNotEmpty
      ? customUrl
      : (Platform.isIOS
          ? 'http://localhost:3000/produtos'
          : 'http://10.0.2.2:3000/produtos');

  Future<dynamic> request(String method, [dynamic id, Map<String, dynamic>? body]) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    final endpoint = id == null ? url : url + '/' + id.toString();
    try {
      final req = await client.openUrl(method, Uri.parse(endpoint));
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final res = await req.close().timeout(const Duration(seconds: 12));
      final text = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('Erro HTTP ' + res.statusCode.toString() +
            (text.isEmpty ? '' : ': ' + text));
      }
      return text.isEmpty ? null : jsonDecode(text);
    } on SocketException {
      throw Exception('Sem conexão com a API. Confira o servidor e o endereço ' + endpoint);
    } finally {
      client.close(force: true);
    }
  }

  Future<List<Produto>> listar() async {
    final result = await request('GET');
    if (result is! List) throw Exception('A API não retornou uma lista de produtos.');
    return result.whereType<Map<String, dynamic>>().map(Produto.fromJson).toList();
  }
}

class ProdutosPage extends StatefulWidget {
  const ProdutosPage({super.key});
  @override
  State<ProdutosPage> createState() => _ProdutosPageState();
}

class _ProdutosPageState extends State<ProdutosPage> {
  final api = ProdutosApi();
  List<Produto> produtos = [];
  bool carregando = true;
  String? erro;

  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    setState(() { carregando = true; erro = null; });
    try {
      final itens = await api.listar();
      if (mounted) setState(() => produtos = itens);
    } catch (e) {
      if (mounted) setState(() => erro = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => carregando = false);
    }
  }

  void aviso(String texto, {bool falha = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: falha ? Colors.red.shade800 : const Color(0xFF275B4B),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> formulario([Produto? existente]) async {
    final dados = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => ProdutoFormPage(produto: existente),
      ),
    );
    if (dados == null || !mounted) return;
    try {
      if (existente == null) {
        await api.request('POST', null, dados);
      } else {
        await api.request('PUT', existente.id, dados);
      }
      await carregar();
      if (mounted) aviso(existente == null ? 'Produto cadastrado.' : 'Produto atualizado.');
    } catch (e) {
      if (mounted) aviso(e.toString().replaceFirst('Exception: ', ''), falha: true);
    }
  }
  Future<void> excluir(Produto p) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Excluir produto?'),
      content: Text('Deseja remover ' + p.descricao + '?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
      ],
    ));
    if (ok != true) return;
    try {
      await api.request('DELETE', p.id);
      await carregar();
      aviso('Produto excluído.');
    } catch (e) {
      aviso(e.toString().replaceFirst('Exception: ', ''), falha: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('VITRINE', style: TextStyle(fontSize: 11, letterSpacing: 2)),
        Text('Loja de Roupas', style: TextStyle(fontWeight: FontWeight.bold)),
      ]),
      actions: [IconButton(onPressed: carregar, icon: const Icon(Icons.refresh), tooltip: 'Atualizar')],
    ),
    body: RefreshIndicator(
      onRefresh: carregar,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(color: const Color(0xFF275B4B), child: Padding(
            padding: const EdgeInsets.all(22),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(produtos.length.toString().padLeft(2, '0'),
                  style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold)),
                const Text('produtos na vitrine', style: TextStyle(color: Colors.white70)),
              ])),
              const Icon(Icons.checkroom, color: Colors.white70, size: 54),
            ]),
          )),
          const SizedBox(height: 18),
          Row(children: [
            const Expanded(child: Text('Sua coleção', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
            TextButton.icon(onPressed: carregar, icon: const Icon(Icons.sync), label: const Text('GET')),
          ]),
          if (carregando) const Padding(padding: EdgeInsets.all(36), child: Center(child: CircularProgressIndicator())),
          if (!carregando && erro != null) Card(child: Padding(
            padding: const EdgeInsets.all(18), child: Column(children: [
              const Icon(Icons.wifi_off, color: Colors.red, size: 36),
              const SizedBox(height: 8), Text(erro!, textAlign: TextAlign.center),
              TextButton(onPressed: carregar, child: const Text('Tentar novamente')),
            ]),
          )),
          if (!carregando && erro == null && produtos.isEmpty) const Card(child: Padding(
            padding: EdgeInsets.all(28), child: Column(children: [
              Icon(Icons.inventory_2_outlined, size: 40),
              SizedBox(height: 8), Text('Nenhum produto cadastrado ainda.'),
            ]),
          )),
          ...produtos.map((p) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.dry_cleaning_outlined)),
              title: Text(p.descricao, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Tamanho ' + p.tamanho + '  •  R\$ ' +
                  p.preco.toStringAsFixed(2).replaceAll('.', ',')),
              trailing: PopupMenuButton<String>(
                onSelected: (a) => a == 'editar' ? formulario(p) : excluir(p),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'editar', child: Text('Editar')),
                  PopupMenuItem(value: 'excluir', child: Text('Excluir')),
                ],
              ),
            ),
          )),
        ],
      ),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => formulario(), icon: const Icon(Icons.add), label: const Text('Novo produto'),
    ),
  );
}


class ProdutoFormPage extends StatefulWidget {
  const ProdutoFormPage({super.key, this.produto});

  final Produto? produto;

  @override
  State<ProdutoFormPage> createState() => _ProdutoFormPageState();
}

class _ProdutoFormPageState extends State<ProdutoFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descricao;
  late final TextEditingController _tamanho;
  late final TextEditingController _preco;

  @override
  void initState() {
    super.initState();
    _descricao = TextEditingController(text: widget.produto?.descricao ?? '');
    _tamanho = TextEditingController(text: widget.produto?.tamanho ?? '');
    _preco = TextEditingController(
      text: widget.produto == null
          ? ''
          : widget.produto!.preco.toString().replaceAll('.', ','),
    );
  }

  @override
  void dispose() {
    _descricao.dispose();
    _tamanho.dispose();
    _preco.dispose();
    super.dispose();
  }

  void _salvar() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop({
      'descricao': _descricao.text.trim(),
      'tamanho': _tamanho.text.trim(),
      'preco': double.parse(_preco.text.trim().replaceAll(',', '.')),
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.produto == null ? 'Novo produto' : 'Editar produto'),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Preencha os dados da peça.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _descricao,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                  hintText: 'Ex.: Camiseta de algodão',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe a descrição.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _tamanho,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Tamanho',
                  hintText: 'P, M, G...',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe o tamanho.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _preco,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Preço',
                  prefixText: 'R\$ ',
                  hintText: '0,00',
                ),
                validator: (value) {
                  final parsed = double.tryParse(
                    (value ?? '').trim().replaceAll(',', '.'),
                  );
                  return parsed == null || parsed <= 0
                      ? 'Informe um preço válido.'
                      : null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _salvar,
                  icon: const Icon(Icons.check),
                  label: const Text('Salvar produto'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
