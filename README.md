# Loja de Roupas

Aplicativo Flutter que consome a API REST da avaliação e permite listar, cadastrar, editar e excluir produtos.

## Rotas

- GET /produtos lista id, descricao, tamanho e preco.
- POST /produtos cadastra descricao, tamanho e preco.
- PUT /produtos/:id atualiza os três campos.
- DELETE /produtos/:id remove o produto.
- O id é gerado pela API.

## Executar no Android Emulator

Requisitos: Flutter configurado, Android Studio com emulador e API da avaliação ligada na porta 3000.

No PowerShell, abra esta pasta e rode:

    flutter pub get
    flutter emulators
    flutter emulators --launch ID_DO_EMULADOR
    flutter run

O endereço padrão no emulador Android é http://10.0.2.2:3000/produtos (10.0.2.2 representa o computador). Para aparelho físico, use o IP local do computador:

    flutter run --dart-define=API_BASE_URL=http://IP_DO_COMPUTADOR:3000/produtos

A tela inicial busca os produtos. Use Novo produto para cadastrar e o menu de cada item para editar ou excluir. A exclusão pede confirmação. Atualize pelo ícone ou arrastando a lista. Erros da API aparecem na tela.

O enunciado exige que este repositório permaneça público e contenha os fontes Flutter e instruções de execução.