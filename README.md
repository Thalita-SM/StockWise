<<<<<<< HEAD
StockWise — Documentação do Projeto

Sistema de controle de estoque desenvolvido em **Flutter** com autenticação e banco de dados via **Supabase**.


Descrição do Aplicativo

O StockWise é um aplicativo mobile multiplataforma (Android/iOS) para gerenciamento de estoque de produtos. Permite que usuários autenticados cadastrem, visualizem, editem e excluam produtos, com controle de quantidade, alertas de estoque baixo e visão geral do inventário em tempo real.
Casos de uso típicos: pequenos negócios, almoxarifados, lojas e revendedores que precisam de controle simples e eficiente de mercadorias.


Funcionalidades Principais

Autenticação
- Cadastro com nome, e-mail e senha
- Login com e-mail e senha via Supabase Auth
- Logout seguro
- Proteção de rotas (apenas usuários autenticados acessam telas protegidas)
- Tratamento de erros: e-mail já cadastrado, credenciais inválidas, campos vazios, senha curta

Produtos (CRUD completo)
| Operação | Descrição |
|----------|-----------|
| **Criar** | Formulário com nome, descrição, categoria, preço, quantidade e estoque mínimo |
| **Ler** | Listagem com busca por texto, filtro por categoria e ordenação |
| **Atualizar** | Edição completa do produto + ajuste rápido de quantidade (+/-) |
| **Deletar** | Exclusão com confirmação via dialog |

### Dashboard
- Cards de resumo: total de produtos, itens em estoque, valor total, alertas de estoque baixo e sem estoque
- Badges visuais de status (Em estoque / Estoque baixo / Sem estoque)
- Pull-to-refresh para atualizar dados

### Perfil do Usuário
- Visualização de nome, e-mail e data de cadastro
- Edição do nome
- Botão de logout

---

Tecnologias Utilizadas

| Tecnologia | Versão | Uso |
|-----------|--------|-----|
| Flutter | ≥ 3.0 | Framework UI multiplataforma |
| Dart | ≥ 3.0 | Linguagem de programação |
| Supabase Flutter | 2.3.4 | Autenticação + Banco de dados |
| supabase_flutter | ^2.3.4 | SDK Supabase para Flutter |
| flutter_slidable | ^3.1.0 | Swipe para editar/excluir |
| intl | ^0.19.0 | Formatação de datas e moedas |
| fl_chart | ^0.68.0 | Gráficos (extensível) |
| shimmer | ^3.0.0 | Loading skeleton |

---
Estrutura do Projeto

stockwise/
├── lib/
│   ├── main.dart                    # Ponto de entrada, tema e rotas
│   ├── screens/
│   │   ├── splash_screen.dart       # Tela de carregamento + verificação de sessão
│   │   ├── login_screen.dart        # Tela de login
│   │   ├── register_screen.dart     # Tela de cadastro
│   │   ├── home_screen.dart         # Dashboard + lista de produtos
│   │   ├── product_form_screen.dart # Formulário de criação/edição
│   │   ├── product_detail_screen.dart # Detalhes + controle de quantidade
│   │   └── profile_screen.dart      # Perfil do usuário
│   ├── services/
│   │   ├── auth_service.dart        # Autenticação (login, register, logout, perfil)
│   │   └── database_service.dart    # CRUD de produtos no Supabase
│   ├── models/
│   │   ├── product.dart             # Modelo Product + enums de status
│   │   └── app_user.dart            # Modelo AppUser
│   └── widgets/
│       ├── app_text_field.dart      # Campo de texto reutilizável
│       ├── loading_button.dart      # Botão com estado de loading
│       ├── stock_badge.dart         # Badge de status do estoque
│       └── summary_card.dart        # Card do dashboard
├── supabase_schema.sql              # Script SQL para configurar o banco
├── pubspec.yaml                     # Dependências
└── README.md                        # Esta documentação
```

---

Instruções para Executar o Projeto

### Pré-requisitos

- Conta no [Supabase](https://supabase.com) (gratuita)
- Android Studio / VS Code com extensões Flutter

### 1. Configurar o Supabase

1. Acesse [supabase.com](https://supabase.com) e crie um novo projeto
2. No painel do projeto, vá em **SQL Editor**
3. Cole e execute o conteúdo de `supabase_schema.sql`
4. Vá em **Project Settings → API** e copie:
   - **Project URL** (ex: `https://abcxyz.supabase.co`)
   - **anon / public key**
5. Em **Authentication → Settings**, confirme que **Email Auth** está habilitado
6. (Opcional) Desative "Confirm email" para testes locais mais ágeis

### 2. Configurar as credenciais no app

Abra `lib/main.dart` e substitua:

```dart
await Supabase.initialize(
  url: 'https://SEU_PROJECT_ID.supabase.co',  
  anonKey: 'SUA_ANON_KEY',                     
);
```

### 3. Instalar dependências

```bash
flutter pub get
```

### 4. Executar

```bash
# Dispositivo físico ou emulador conectado
flutter run

# Build para Android
flutter build apk --release

# Build para iOS (macOS necessário)
flutter build ios --release
```

---

Autenticação — Como Funciona

### Supabase Authentication
O app usa **Supabase Auth com e-mail e senha**. Ao fazer login ou cadastro, o Supabase retorna um token JWT armazenado localmente pelo SDK.

**Fluxo de autenticação:**
```
Splash → verifica sessão existente
  ├─ Sessão ativa → Home
  └─ Sem sessão → Login
         ↓
    Login / Cadastro via Supabase Auth
         ↓
    Token JWT salvo localmente (automático)
         ↓
    Home (rotas protegidas)
         ↓
    Logout → limpa sessão → Login
```

### Proteção de rotas
A `SplashScreen` verifica `supabase.auth.currentSession`. Se não houver sessão, redireciona para `/login`. As demais telas são acessíveis apenas após autenticação.

### Erros tratados
| Código Supabase | Mensagem exibida |
|-----------------|------------------|
| invalid_credentials | E-mail ou senha inválidos. |
| user already registered | Este e-mail já está cadastrado. |
| email not confirmed | Verifique sua caixa de entrada. |
| weak_password | Senha deve ter ao menos 6 caracteres. |
| rate limit | Muitas tentativas. Aguarde. |

---

Banco de Dados — Como Funciona

### Tabelas

**`profiles`** — dados complementares do usuário
```
id (UUID) • email • full_name • avatar_url • created_at • updated_at
```

**`products`** — produtos do estoque
```
id (UUID) • user_id (FK) • name • description • category
price • quantity • min_stock • image_url • created_at • updated_at
```

### Row Level Security (RLS)
Todas as tabelas têm **RLS habilitado**. Cada usuário só lê e modifica seus próprios dados — as políticas garantem isso no nível do banco de dados, não apenas na lógica do app.

### Trigger automático
Um trigger cria automaticamente o perfil do usuário na tabela `profiles` após cada cadastro via `auth.users`.

---

## 🎨 Design System

- **Cor primária:** `#00C896` (verde esmeralda)
- **Perigo/Delete:** `#FF6B6B` (coral)
- **Aviso:** `#FFB800` (âmbar)
- **Info:** `#4ECDC4` (turquesa)
- Suporte a **tema claro e escuro** via `ThemeMode.system`
- Raio de borda padrão: 12-16px
- Cards sem elevação (elevation: 0) para visual limpo

---

Projeto desenvolvido como trabalho acadêtico de desenvolvimento mobile multiplataforma com Flutter e Supabase.
=======
# StockWise
>>>>>>> 169bdb9a0fe29df929429a781841ca745ab34600
