<div align="center">

# 🍋 Idle Restaurant

**De uma pequena barraca de limonada a um império de restaurantes.**

![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Language-GDScript-355570)
![Status](https://img.shields.io/badge/Status-Em%20desenvolvimento-E6AD42)
![Genre](https://img.shields.io/badge/Gênero-Idle%20Tycoon-599B76)

*Um projeto de desenvolvimento de jogos 3D, aprendizado prático e arquitetura de gameplay.*

[Sobre](#sobre-o-projeto) · [Gameplay](#gameplay) · [Arquitetura](#arquitetura) · [Como executar](#como-executar) · [Roadmap](#roadmap)

</div>

---

## Sobre o projeto

**Idle Restaurant** é um protótipo de jogo de gerenciamento de restaurantes em 3D, inspirado na progressão incremental de jogos como *Eatventure*.

A proposta é começar com um pequeno estabelecimento, automatizar a produção, contratar funcionários, investir os lucros em melhorias e construir, gradualmente, uma rede de restaurantes.

O projeto nasceu como uma experiência prática de aprendizado em **Godot e GDScript**, com foco em sistemas reutilizáveis, programação orientada a dados, inteligência artificial para NPCs e economia de jogos.

Mais do que aumentar números, o objetivo é fazer com que o jogador consiga **ver sua evolução dentro do mundo do jogo**.

## Gameplay

O ciclo principal planejado é:

```mermaid
flowchart LR
    A[Atender clientes] --> B[Produzir e vender]
    B --> C[Ganhar dinheiro]
    C --> D[Investir em melhorias]
    D --> E[Expandir e automatizar]
    E --> A
```

A progressão será dividida em duas camadas:

- **Local:** níveis das estações, capacidade produtiva e contratação de funcionários.
- **Permanente:** expansão para novos restaurantes, equipamentos, melhorias globais e outros elementos de RPG.

Essas mecânicas ainda estão em desenvolvimento; o projeto atual contém a fundação técnica do protótipo.

## Estado atual

- [x] Cenário 3D inicial com câmera ortográfica e iluminação ambiente.
- [x] Estações reutilizáveis de limonada, hambúrguer e pizza.
- [x] Dados de alimentos configuráveis por Resources personalizados.
- [x] Materiais independentes para cada estação.
- [x] Colisões do cenário e dos funcionários.
- [x] Cena reutilizável de funcionário com `CharacterBody3D` e `NavigationAgent3D`.
- [x] Navegação autônoma por NavMesh, desvio local RVO e rotação suave.
- [x] Máquina de estados dos funcionários, ações temporizadas e entrega de alimentos (implementação inicial, teste de execução pendente).
- [x] Feedback visual do estado, alimento transportado, percentual de preparo, valor flutuante de venda e contador de entregas (protótipo).
- [x] Clientes com entrada, pedido, espera, consumo e saída; fila de pedidos e atribuição dinâmica de tarefas.
- [x] Reservas exclusivas de estações e reentrada de pedidos após falha.
- [x] Economia inicial: saldo em moedas e receita por entrega concluída.
- [x] Início incremental com uma estação, um funcionário, um cliente e 6 moedas.
- [x] Níveis de estação, desbloqueios, contratação, capacidade de clientes e melhorias de produção.
- [x] Painel interativo de compras, com limites, preços e validação de saldo.
- [x] Modo sandbox para testar o cenário completo.
- [x] Salvamento local automático com dois checkpoints, restauração e validação de dados.
- [ ] Campanha de restaurantes e ganhos offline.

## Tecnologias

| Tecnologia | Aplicação |
| --- | --- |
| Godot 4.7.2 Standard | Engine de desenvolvimento |
| GDScript tipado | Lógica e sistemas de gameplay |
| Mobile Renderer | Renderização 3D com foco em simplicidade |
| Jolt Physics | Física e colisões |
| Scenes e Resources | Composição e configuração de entidades reutilizáveis |
| Git e GitHub | Versionamento e acompanhamento do desenvolvimento |

O desenvolvimento tem como plataformas de referência Windows e macOS (Apple Silicon). O formato inicial é vertical, com resolução-base de 720 × 1280 e direção artística low poly. A publicação para dispositivos móveis é uma possibilidade futura.

## Arquitetura

O projeto adota a composição de Nodes e Scenes da Godot e separa **definições de dados** de **estado e comportamento em runtime**.

```mermaid
flowchart TD
    R["restaurant.tscn"] --> S["station.tscn"]
    R --> W["worker.tscn"]
    S --> L["station.gd"]
    L --> F["FoodData (Resource)"]
    F --> A["lemonade.tres"]
    F --> B["burger.tres"]
    F --> C["pizza.tres"]
    W --> N["NavigationAgent3D"]
    W --> P["CollisionShape3D"]
    W --> BRAIN["WorkerBrain (FSM)"]
    BRAIN --> TIMER["ActionTimer"]
    BRAIN --> L
    R --> RC["restaurant.gd"]
    RC --> TM["TaskManager"]
    TM --> BRAIN
    TM --> CUSTOMER["RestaurantCustomer"]
    TM --> ORDER["RestaurantOrder"]
    RC --> ECO["RestaurantEconomy"]
    RC --> PROG["RestaurantProgression"]
    PROG --> CFG["RestaurantBalance (Resource)"]
    PROG --> ECO
    PROG --> TM
    RC --> HUD["ProgressionHUD"]
    RC --> SAVE["RestaurantSaveStore"]
    SAVE --> PROG
```

Uma mesma cena de estação pode representar diferentes produtos apenas trocando o Resource de alimento e o material no Inspector. Isso reduz duplicação e facilita a criação de conteúdo.

A inteligência artificial inicial combina máquinas de estados finitos (FSM), ações temporizadas, Signals e navegação por NavMesh. O `WorkerBrain` controla o comportamento enquanto `Worker` continua responsável pela movimentação. O `TaskManager` recebe pedidos dos espaços de atendimento desbloqueados, reserva as estações e distribui as tarefas aos funcionários disponíveis. O `RestaurantOrder` guarda os dados de cada pedido; `RestaurantEconomy` recebe apenas as vendas concluídas. O controlador do restaurante conecta esses componentes e atualiza a interface. `RestaurantProgression` controla as compras e `ProgressionHUD` apresenta preços, níveis e disponibilidade. Clientes percorrem trajetos curtos e independentes no lado de atendimento do balcão, em vagas reutilizáveis. O pedido só entra na fila após a chegada; após a venda, o cliente consome, sai e libera a vaga para uma nova visita. O estado econômico e a progressão são persistidos localmente pelo `RestaurantSaveStore`.

### Ciclo autônomo atual

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> MovingToStation: pedido atribuído
    Idle --> Parking: sem tarefas
    Parking --> Idle: chegada ou falha
    Parking --> MovingToStation: novo pedido
    MovingToStation --> Producing: chegada
    Producing --> MovingToCounter: timer
    MovingToCounter --> Delivering: chegada
    Delivering --> Idle: entrega e venda
    MovingToStation --> RetryWait: falha ou timeout
    MovingToCounter --> RetryWait: falha ou timeout
    RetryWait --> Idle: timer; pedido volta à fila
```

O tempo de produção deriva do Resource FoodData e das melhorias vigentes no começo da preparação. O preço da venda é fixado no momento da atribuição do pedido, considerando o nível da estação. O gerenciador mantém uma reserva por estação até a conclusão da entrega ou falha da tarefa; uma entrega válida libera a estação e credita a receita uma única vez. Em caso de falha, o pedido volta à fila com uma pausa antes de nova tentativa. Esta política inicial é conservadora e pode ser otimizada posteriormente.

### Ciclo de atendimento dos clientes

```mermaid
stateDiagram-v2
    [*] --> Empty
    Empty --> Entering: nova visita
    Entering --> Ready: chegada ao balcão
    Ready --> Waiting: pedido criado
    Waiting --> Assigned: tarefa atribuída
    Assigned --> Waiting: falha e retorno à fila
    Assigned --> Eating: venda confirmada
    Eating --> Leaving: consumo concluído
    Leaving --> Empty: saída concluída
```

A entrada e a saída usam movimentação linear em três pequenas faixas livres, sem atravessar a área dos funcionários. A vaga continua ocupada visualmente durante o consumo e a saída; o intervalo entre visitantes começa somente depois da saída. O cliente ainda não usa NavMesh, nem procura mesas dinamicamente. O preparo exibe uma barra textual de progresso vinculada ao Timer do funcionário e a entrega mostra o valor da venda com uma breve animação de texto ascendente.

### Progressão inicial

O modo normal começa com 6 moedas, uma estação de limonada no nível 1, um funcionário e um cliente. O cenário contém espaços bloqueados, representados por estações cinza; as colisões estáticas e o NavMesh são preservados para permitir desbloqueios sem novo bake. O modo sandbox pode ser ativado pelo Inspector do nó Restaurant (sandbox_mode) e libera as três estações, funcionários e clientes no nível inicial.

| Compra | Custo inicial / condição |
| --- | --- |
| Nível da limonada | 10 moedas |
| Hamburguer | 100 moedas e limonada no nível 5 |
| Pizza | 550 moedas e hambúrguer no nível 5 |
| Segundo / terceiro funcionário | 30 / 180 moedas |
| Segundo / terceiro cliente | 13 / 175 moedas |
| Produção x2 / x4 | 75 / 350 moedas |

Cada nível aumenta a receita-base por um fator de 1,08; marcos nos níveis 10 e 25 multiplicam o lucro por 2 cada. O custo de subir de nível cresce por um fator de 1,20 (arredondado para cima). Os valores são propostas iniciais, configuráveis em `resources/progression/starter_balance.tres`; ainda não constituem um balanceamento validado em gameplay.

### Salvamento local

O modo normal grava automaticamente após cada venda confirmada e após cada compra completamente aplicada. Na primeira execução cria um checkpoint inicial. Na próxima abertura, os níveis das estações, saldo, total de vendas, gastos, funcionários, vagas de clientes e multiplicador de produção são restaurados antes da distribuição de tarefas.

São utilizados dois arquivos JSON alternados em `user://restaurant_save_0.json` e `user://restaurant_save_1.json`. Cada checkpoint contém uma versão de esquema, uma geração e um timestamp. A leitura escolhe a maior geração válida; uma gravação incompleta não substitui o outro checkpoint. Saves inválidos não são carregados. Caso nenhum seja válido, ou exista um save de versão futura, a gravação fica bloqueada para preservar os arquivos originais.

O sandbox não lê nem grava o progresso normal. Os pedidos em andamento, posições dos personagens e timers são reiniciados após carregar; não são contabilizadas vendas incompletas. O timestamp prepara o suporte a ganhos offline, que ainda não estão implementados. A persistência é local, não sincronizada entre computadores.

### Estrutura do projeto

```text
idle-restaurant/
├── assets/
│   └── materials/
├── resources/
│   ├── foods/
│   └── progression/
│       └── starter_balance.tres
├── scenes/
│   ├── characters/
│   │   ├── worker.tscn
│   │   └── customer.tscn
│   ├── restaurants/
│   │   └── restaurant.tscn
│   └── stations/
│       └── station.tscn
├── scripts/
│   ├── resources/
│   │   ├── food_data.gd
│   │   └── restaurant_balance.gd
│   ├── station.gd
│   ├── worker.gd
│   ├── worker_brain.gd
│   ├── restaurant.gd
│   ├── restaurant_order.gd
│   ├── task_manager.gd
│   ├── customer.gd
│   ├── restaurant_economy.gd
│   ├── restaurant_progression.gd
│   ├── progression_hud.gd
│   └── restaurant_save_store.gd
├── tests/
│   ├── smoke_restaurant.gd
│   ├── smoke_progression.gd
│   ├── smoke_customer.gd
│   └── smoke_save.gd
├── .gitignore
├── project.godot
└── README.md
```

## Como executar

### Pré-requisitos

- [Godot 4.7.2 Standard](https://godotengine.org/download/) (não é necessário instalar a edição .NET).
- [Git](https://git-scm.com/), caso queira clonar o repositório.

### Instalação

1. Clone o repositório:

   ```bash
   git clone https://github.com/MauricioIkeda/idle-restaurant.git
   ```

2. Abra o Project Manager da Godot e selecione **Import**.
3. Selecione o arquivo `project.godot` dentro da pasta clonada.
4. Abra o projeto e aguarde a importação dos recursos.
5. Pressione **F5** para executar a cena principal.

Não há dependências externas de gameplay ou assets adicionais necessários nesta etapa.

### Teste manual do ciclo de trabalho

Após importar o projeto e executar com F5:

1. Em uma instalação sem save prévio, confirme que há 6 moedas, uma estação ativa, um funcionário e um cliente.
2. Aguarde a primeira venda de limonada e compre o nível 2 por 10 moedas. O saldo esperado após a compra é 2 moedas, se não houver outra venda.
3. Verifique a chegada e saída dos clientes, o percentual de preparo e o item colorido durante o transporte. Na venda, confira o texto flutuante de receita.
4. Confirme que o contador aumenta uma vez por entrega e que o saldo incorpora o preço ajustado pelo nível.
5. Compre novas vagas de cliente, funcionários, melhorias de velocidade e desbloqueios; no modo sandbox, confirme o funcionamento com todas as vagas ativas.
6. Feche e reabra o jogo após uma compra para conferir se saldo, níveis e capacidades foram restaurados.
7. Para testar recuperação, mova temporariamente um DeliveryPoint para fora da área navegável e verifique que o funcionário entra em espera e tenta novamente, sem contabilizar uma entrega falsa. Restaure a posição após o teste.

### Smoke test automatizado

Após importar o projeto no editor, execute com a Godot no PATH:

```bash
godot --headless --path . --script res://tests/smoke_restaurant.gd
godot --headless --path . --script res://tests/smoke_progression.gd
godot --headless --path . --script res://tests/smoke_customer.gd
godot --headless --path . --script res://tests/smoke_save.gd
```

O primeiro teste utiliza o modo sandbox e verifica seis vendas distintas em 3.600 ticks físicos, equivalência entre tarefas ativas e reservas, limite de pedidos por clientes e consistência entre vendas e saldo. O segundo verifica a primeira venda real no modo normal, a compra do primeiro nível, requisitos de desbloqueio, limites de capacidade e contabilização de gastos; utiliza crédito sintético somente no próprio teste para validar as compras mais caras. O terceiro verifica isoladamente as transições do cliente, incluindo bloqueio de pedido prematuro, falha de tarefa, consumo, saída única e reutilização da vaga. O quarto verifica o ciclo de salvamento e restauração, rejeição de dados inválidos, recuperação após corrupção do checkpoint mais recente e proteção de formatos futuros. Os testes não modificam o save normal; o teste de salvamento usa arquivos temporários isolados. Os testes retornam 0 em caso de sucesso ou 1 em caso de falha.

A implementação foi revisada estaticamente; a execução na Godot e o smoke test ainda precisam ser validados.

## Roadmap

O desenvolvimento é dividido em módulos práticos, cada um com objetivos incrementais.

| Módulo | Conteúdo | Status |
| :---: | --- | --- |
| 01 | Fundamentos da Godot | ✅ Concluído |
| 02 | Movimentação e navegação | ✅ Concluído |
| 03 | Máquinas de estados | 🚧 Implementação inicial, validação pendente |
| 04 | Pedidos e gerenciamento de tarefas | 🚧 Implementação inicial, validação pendente |
| 05 | Economia incremental | 🚧 Compras e níveis implementados; balanceamento e testes pendentes |
| 06 | Sistemas modulares | 📋 Planejado |
| 07 | Interface e experiência do jogador | 🚧 Painel inicial de compras |
| 08 | Progressão e automação | 🚧 Desbloqueios locais iniciais |
| 09 | Salvamento e ganhos offline | 🚧 Salvamento local implementado; testes e ganhos offline pendentes |
| 10 | Elementos de RPG | 📋 Planejado |
| 11 | Expansão do império | 📋 Planejado |
| 12 | Polimento e publicação | 📋 Planejado |

## Filosofia de desenvolvimento

- Começar simples e evoluir com necessidades reais de gameplay.
- Preferir composição, reutilização e dados configuráveis.
- Validar funcionalidades antes de adicionar complexidade.
- Otimizar com base em medições, não em suposições.
- Construir um jogo funcional enquanto se aprende a arquitetura por trás de cada sistema.

## Referências e autoria

Desenvolvido por [MauricioIkeda](https://github.com/MauricioIkeda) como projeto pessoal de estudos em desenvolvimento de jogos.

*Eatventure*, da Lessmore, é uma referência de design. Idle Restaurant é um projeto independente, sem afiliação com o jogo original, e não utiliza seu código-fonte.

Este repositório ainda não possui uma licença de distribuição definida.

---

<div align="center">

**Produzir. Vender. Melhorar. Expandir.**

Feito com Godot 💙

</div>
