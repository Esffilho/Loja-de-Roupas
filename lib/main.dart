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
    final form = GlobalKey<FormState>();
    final descricao = TextEditingController(text: existente?.descricao ?? '');
    final tamanho = TextEditingController(text: existente?.tamanho ?? '');
    final preco = TextEditingController(
      text: existente == null ? '' : existente.preco.toString().replaceAll('.', ','),
    );
    final dados = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Form(
          key: form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(existente == null ? 'Novo produto' : 'Editar produto',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 18),
            TextFormField(controller: descricao, decoration: const InputDecoration(labelText: 'Descrição'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Informe a descrição' : null),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextFormField(controller: tamanho, decoration: const InputDecoration(labelText: 'Tamanho'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Informe o tamanho' : null)),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: preco, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Preço (R\$)'),
                validator: (v) => double.tryParse((v ?? '').replaceAll(',', '.')) == null ? 'Preço inválido' : null)),
            ]),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(ctx, {
                    'descricao': descricao.text.trim(),
                    'tamanho': tamanho.text.trim(),
                    'preco': double.parse(preco.text.replaceAll(',', '.')),
                  });
                }
              },
              child: const Text('Salvar produto'),
            )),
          ]),
        ),
      ),
    );
    descricao.dispose(); tamanho.dispose(); preco.dispose();
    if (dados == null) return;
    try {
      if (existente == null) {
        await api.request('POST', null, dados);
      } else {
        await api.request('PUT', existente.id, dados);
      }
      await carregar();
      aviso(existente == null ? 'Produto cadastrado.' : 'Produto atualizado.');
    } catch (e) {
      aviso(e.toString().replaceFirst('Exception: ', ''), falha: true);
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

