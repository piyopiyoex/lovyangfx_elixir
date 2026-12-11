# 0002: direct BGRA32 の画像転送を native adapter で補正する

## 状態

採用。対象形式の host regression と Raspberry Pi 3 の主要な実機描画で確認済み。

## 背景

共通 API 整合化の実機検証で RGB565 画像転送、回転中の転送、sprite の affine 転送に色化けが見つかった。さらに低色深度の拡張デモで、D1 実行時に SSH 切断と Raspberry Pi の再起動が発生した。

LovyanGFX 1.3.1 の内部画素形式と対象 Linux framebuffer の byte order が異なる。加えて、palette source から BGRA32 への変換 callback が選ばれない経路と、RGB332 から BGRA32 への色変換経路に問題があった。

再起動時の backtrace は取得できておらず、native fault と watchdog reset の正確な関係は確定していない。詳細な観測と boot ID は [低色深度 framebuffer worklog](../worklog/20261211-nerves-low-depth-palette-framebuffer.md) に記録する。

## 決定

- 公開 API、共通 LE RGB565 契約、AtomLGFX、上流 submodule は変更しない。
- SpriteFramebufferPanel を対象 BGRA32 direct framebuffer の adapter 境界とし、byte order、stride、offset、clipping、logical / physical coordinate の変換をここに集約する。
- RGB565 と palette sprite の転送では LovyanGFX の pixelcopy / affine sampling / transparency skip を再利用し、出力 pixel のみ BGRA byte order に変換する。
- palette-backed 1/2/4-bit source で callback が未設定なら、適切な palette-to-BGRA32 callback を補い、null callback のまま上流へ委譲しない。
- RGB332 source は既存の型付き RGB332-to-ARGB conversion を利用し、各 RGB channel を BGRA32 framebuffer に書き込む。
- 対象条件を満たさない framebuffer format は既存の上流経路を利用する。buffered RGB565 mode は別経路として維持する。

## 理由

色順や画素形式の違いは入力データの意味ではなく出力デバイスの責務である。呼び出し側に色変換を要求すると共通 API の移植性を損なう。上流の sampling、rotation、pivot、transparency 処理を再利用すれば、変形アルゴリズムの重複実装を避けられる。

## 影響

- 上流 Panel_fb の protected member と pixelcopy_t の契約に依存するため、LovyanGFX 更新時に再確認する。
- direct_framebuffer_test.exs で palette / RGB332 の色、RGB565 composition、stride、offset、clipping、padding を検証する。
- Raspberry Pi 3 / 公式7インチ DSI の direct BGRA32 で D1/D2/D4/D8/D16/D24、R0〜R7、transform、BasicOps / MovingIcons の表示を確認した。
- writeImageARGB()、writePixels()、他の framebuffer format、alpha blending、性能は保証範囲外。fallback の正しさも一律には保証しない。

## 再評価条件

上流で Linux framebuffer の色形式・stride・offset・pixelcopy が修正された場合、未対応の転送経路で同種の不具合が発生した場合、または実機性能に問題がある場合。
