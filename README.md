# Loja de Roupas

Aplicativo Flutter que consome a API REST da avaliação e permite listar, cadastrar, editar e excluir produtos.

## Rotas

- GET /produtos lista id, descricao, tamanho e preco.
- POST /produtos cadastra os campos descricao, tamanho e preco.
- PUT /produtos/:id atualiza os três campos.
- DELETE /produtos/:id remove o produto.
- O id é gerado pela API.

## Requisitos

Flutter instalado (confira com flutter doctor), API da avaliação rodando na porta 3000 e um emulador Android configurado no Android Studio.

## Executar no Android Emulator

Abra o PowerShell nesta pasta e rode:

    flutter pub get
    flutter emulators
    flutter emulators --launch ID_DO_EMULADOR
    flutter run

No emulador, 10.0.2.2 aponta para o computador. O endereço padrão do app é http://10.0.2.2:3000/produtos.

Para usar aparelho físico, configure o IP local do computador:

    flutter run --dart-define=API_BASE_URL=http://IP_DO_COMPUTADOR:3000/produtos

O aparelho e o computador devem estar na mesma rede Wi-Fi.

## Executar no simulador iOS

No macOS, rode:

    flutter run --dart-define=API_BASE_URL=http://localhost:3000/produtos

## Uso

A tela inicial busca os produtos. Use Novo produto para cadastrar e o menu de cada item para editar ou excluir. A exclusão pede confirmação. Atualize pelo ícone ou arrastando a lista. Erros da API aparecem na tela.

## Entrega

O enunciado exige que o repositório GitHub seja público e contenha os arquivos-fonte e um README com as instruções de execução.
