# Shell Wayland autoral

> **Status** rascunho  
> **Criado** 2026-11-23

## Pergunta

Qual é o menor shell Wayland autoral que vale manter, e quanto custa se aproximar do Noctalia?

## Método

Busca no GitHub por `wayland desktop shell`, `quickshell desktop shell` e `rust wayland shell layer`. Consulta de metadados pela API do GitHub em 2026-11-23. Seleção de repositórios ativos e sem classificação de fork na API. Leitura de código e documentação. Sem benchmark ou teste em sessão gráfica.

## Projetos encontrados

| Projeto | Abordagem | Estrelas | Último push UTC | Licença |
| --- | --- | ---: | --- | --- |
| [Noctalia](https://github.com/noctalia-dev/noctalia) | C++23, Wayland e OpenGL ES, UI própria, plugins Luau | 12.200 | 2026-11-22 | MIT |
| [Dux Shell](https://github.com/duxlabs-dev/dux-shell) | Qt/QML via Quickshell, serviços e CLI em Go | 9.182 | 2026-11-23 | MIT |
| [Caelestia](https://github.com/caelestia-dots/shell) | Quickshell/QML com módulos e animações, integração documentada com Hyprland | 13.502 | 2026-11-23 | GPL-3.0 |
| [Waybar](https://github.com/Alexays/Waybar) | Barra em C++ com gtkmm e gtk-layer-shell | 12.193 | 2026-11-21 | MIT |
| [AGS](https://github.com/Aylur/ags) | CLI e exemplos de Astal/Gnim, caminho TypeScript e GTK | 3.118 | 2026-11-04 | GPL-3.0 |
| [GPUI Shell](https://github.com/andre-brandao/gpui-shell) | Barra, launcher e central em Rust com GPUI, em estágio inicial | 181 | 2026-11-05 | Não identificada |

## Arquitetura observada

- Noctalia usa Meson e C++23. O loop integra Wayland, D-Bus, timers e inotify. A UI separa estado, layout e desenho. A biblioteca própria cuida de controles, renderização e entrada. [Arquitetura](https://github.com/noctalia-dev/noctalia/blob/main/ARCHITECTURE.md)
- A barra precisa de uma superfície layer-shell e de uma zona exclusiva para reservar espaço no monitor. Workspaces passam por adaptadores, incluindo Umbriel e Niri. Um toolkit resolve parte da infraestrutura visual. A integração do compositor ainda depende dos protocolos ou IPC disponíveis. [Superfície Wayland](https://github.com/noctalia-dev/noctalia/blob/main/src/shell/wayland/layer_surface.cpp) · [Adaptadores](https://github.com/noctalia-dev/noctalia/blob/main/src/compositors/compositor_platform.cpp)
- Dux separa QML em módulos e serviços e mantém backend e CLI em Go. Caelestia monta drawers, fundo e bloqueio em um `ShellRoot` QML. Waybar mostra o custo de manter módulos específicos de cada compositor mesmo em uma barra. [Dux](https://github.com/duxlabs-dev/dux-shell#repository-structure) · [Caelestia](https://github.com/caelestia-dots/shell/blob/main/shell.qml) · [Waybar](https://github.com/Alexays/Waybar/blob/master/meson.build)

## O que já está bem atendido

Barras modulares, launcher, notificações, temas e painéis de sistema têm implementações maduras. Se a motivação for acrescentar widgets, os plugins do Noctalia oferecem um caminho curto, com o custo de depender de sua API e ciclo de releases.

## Lacuna e posicionamento

Hipótese para validar com o autor: shell pequeno com UX própria e integração com o fluxo dos dotfiles. Umbriel como primeiro alvo, com Niri como candidato posterior. O custo é assumir testes de foco, teclado, escala fracionária, hotplug e reconexão.

## Reaproveitamento e esforço

| Caminho | Uso | Estimativa solo em tempo parcial |
| --- | --- | --- |
| Quickshell/QML | Toolkit para validar a interface. Verificar workspaces no Umbriel primeiro. | 1 a 2 fins de semana para a prova de conceito. Algumas semanas para uso diário. |
| Rust com toolkit e suporte a layer-shell | Opção para aprender a integração Wayland e manter o núcleo em Rust. Validar toolkit, entrada e acessibilidade. | Várias semanas para a prova de conceito, dependendo do toolkit. |
| Renderização própria | Referência arquitetural no Noctalia. Implica manter texto, entrada, layout e superfícies. | Meses para um núcleo utilizável. Paridade ampla pode exigir um ano ou mais. |

Estimativas de planejamento, sem execução. A prova de conceito inclui barra, workspaces e painel de áudio. Um shell de uso diário acrescenta tratamento de múltiplos monitores, escala e recuperação. Paridade ampla também envolve notificações, tray, lock/idle, configuração, plugins e suporte por compositor.

## Perguntas em aberto

- Qual fluxo exige mudar o shell e hoje esbarra no Noctalia ou em seus plugins?
- Qual é a prioridade entre identidade visual, integração com Umbriel e aprendizado de Wayland em Rust?
- O primeiro alvo é uso pessoal ou distribuição para outros usuários?
- Qual protocolo ou IPC expõe ao toolkit o estado e a troca de workspaces no Umbriel?

## Revisão do escopo: shell integrada

O objetivo atualizado inclui barra, launcher, notificações e painéis numa experiência única para Wayland, com interface e identidade próprias. O modelo de produto é próximo do Omarchy Shell: um processo Quickshell de longa duração hospeda barra, painéis, overlays, menus, serviços e plugins. [README da shell](https://github.com/basecamp/omarchy/blob/quattro/shell/README.md) · [Contrato técnico](https://github.com/basecamp/omarchy/blob/quattro/docs/omarchy-shell.md)

Dux Shell também reúne UI QML em módulos, serviços e extensibilidade. O checkout local em `~/dev/open-source/dux-shell` é do commit `ead2e7406` de 2026-11-23. [README e estrutura](https://github.com/duxlabs-dev/dux-shell#repository-structure)

Noctalia já entrega um shell amplo, com plugins e integração documentada com Umbriel. O projeto define plugin como via para recursos opcionais e rejeita paridade como motivação suficiente. O diferencial do projeto novo precisa vir de uma experiência concreta desejada pelo autor. [Escopo do Noctalia](https://github.com/noctalia-dev/noctalia/blob/main/SCOPE.md) · [Integração com Umbriel](https://docs.noctalia.dev/umbriel/)

As interfaces do Omarchy e do Dux são escritas em QML, que usa propriedades e componentes de estilo próprios. CSS web não é a linguagem de estilo dessas interfaces. Rust exigiria escolher uma biblioteca UI e manter a integração de shell correspondente.

## Posicionamento atual

Criar uma shell de desktop integrada para o próprio usuário, com fluxo e interface visual próprios, começando na sessão Umbriel e aceitando Noctalia como referência funcional durante o desenvolvimento. A distribuição para outras pessoas e o suporte a vários compositores ainda não estão decididos.

## Perguntas para descoberta

- Que fluxo diário do Noctalia você quer transformar, e como o fluxo atual falha?
- O público inicial é só você ou outros usuários de Wayland desde a primeira versão?
- O resultado deve ser um app de shell configurável, ou a shell opinativa de uma distribuição pessoal baseada em Umbriel?
- Barra, launcher, notificações e painéis formam o primeiro lançamento inteiro, ou qual conjunto entrega uma primeira versão utilizável?
- Você prefere experimentar rápido em QML, ou manter a UI e os serviços em Rust mesmo com o custo maior de integração?

## Motivação confirmada pelo autor

O autor usava e gostava do Noctalia v4. Após migrar para o v5, não se adaptou à interface e tentou aproximá-la do v4 sem ficar satisfeito. A nova shell será um experimento pessoal, com visual mais clean e somente os recursos usados por ele. O código será open-source sob MIT, com o uso próprio como objetivo suficiente e sem expectativa de adoção externa.

Isso define uma lacuna pessoal de experiência e escopo, não uma falta de recursos no mercado. O projeto não precisa competir com o conjunto de funções do Noctalia. Umbriel é o primeiro ambiente de validação porque já é a sessão principal do autor.

## Perguntas pendentes

- Quais recursos concretos do Noctalia v4 fazem parte do uso diário?
- Quais superfícies precisam existir na primeira versão para substituir o v4 no fluxo pessoal?
- Quickshell/QML deixa a interface suficientemente independente e clean para o autor?
- Umbriel é o único compositor-alvo ou Niri também precisa funcionar no primeiro release?

## Recorte inicial informado pelo autor

- Barra
- Launcher
- Notificações
- Painel de controle para Wi-Fi, Bluetooth e som
- Data, hora e calendário
- Temas com cores configuráveis pelo usuário

O tema inicial será Terminal Noir. Dracula e Catppuccin servirão para validar o sistema de cores. O restante será considerado como plugin. A paleta Terminal Noir já existe em `configs/noctalia/palettes/Terminal Noir.json` nos dotfiles e fornece uma fonte local concreta para o tema inicial.

## Posicionamento refinado

Shell clean para uso próprio, com as superfícies que o autor usa no cotidiano e um sistema de temas personalizável. A interface do Noctalia v4 orienta a experiência desejada. O objetivo não é igualar a abrangência do Noctalia v5. Código público com licença MIT é um resultado desejado, mas sucesso não depende de adoção externa.


## Estratégia de validação acordada

Cada superfície será implementada e testada individualmente enquanto o Noctalia continua disponível. A barra experimental deve aparecer na parte inferior do monitor para coexistir visualmente com a barra atual durante os testes. A primeira validação deverá confirmar a superfície layer-shell, o espaçamento reservado e o comportamento no Umbriel.
