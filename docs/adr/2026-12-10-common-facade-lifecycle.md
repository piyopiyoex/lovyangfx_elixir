# ADR: 共通 facade と初期化状態の管理

## 状態

採用。AtomLGFX / LovyanGFX Elixir の共通 facade として実装済み。

## 背景

両ライブラリは描画 API の入口と初期化方法が異なっていた。共通コードを作るには、画面の所有権と初期化状態を明示し、命令リストを一つの描画単位として扱う必要がある。

## 決定

- 公開 facade は AtomLGFX と LovyanGFX とし、アプリ側の alias で描画コードを共有する。
- init / render / display / close と寸法・回転取得を共通の基本操作とする。
- 初期化状態は各 backend の既存 native state と lock を使って管理する。新しい常駐プロセスや第三の共有パッケージは導入しない。
- render は命令リストを順に実行し、既定では末尾に画面反映を行う。display: false は自動反映のみを抑止する。
- close は所有するスプライトと描画リソースを解放する。既存 API は移行期間中維持し、各環境の有用な固有機能は残す。

## 理由

状態管理を新しい GenServer に移すと、既存 NIF の lock・デモ・backend と二重の所有権が生まれる。既存の所有者を利用し、公開 API だけを共通化する方が責務を明確にできる。

## 影響

init は明示的に呼ぶ。二重初期化は already_initialized、未初期化の描画・寸法取得は not_initialized とする。render はトランザクションではなく、途中で失敗した場合も成功済み命令は rollback されない。

LovyanGFX Elixir では MovingIcons 実行中の通常描画・close は resource_busy になる場合があるため、先にデモを停止する。NullBackend は状態・命令を記録するだけで、物理描画や native 排他を再現しない。

## 再評価条件

画面所有権をプロセス単位に変更する場合、または描画の transaction / atomic presentation が必要になった場合。
