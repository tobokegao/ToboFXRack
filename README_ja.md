# TOBO FX RACK

![TOBO FX RACK](docs/screenshot.png)

[English](README.md) ・ [説明書](docs/manual_ja.md)

TOBO FX RACKは、とぼけがおが作ったREAPER用のスクリプトです。選んだトラックのFXをドッカーに横並びで表示し、プラグインのウィンドウを開かずに操作できます。

- どのプラグインも、つまみとスイッチのパネルになります。約120個のプラグインには、カーブやメーター、ボタンの付いた専用のパネルがあります。
- トラックごとに、マクロを8個か16個、モジュレーターを4個使えます。モジュレーターの種類はLFO、エンベロープフォロワー、ステップ、ADSR、ランダム、MIDI、手描きの形、計算です。マクロやモジュレーターからつまみへドラッグすると、つながります。
- ノートを鳴らすステップシーケンサーとトラッカーがあります。トラッカーはつまみも動かせます。
- 並列のFXは上下に重ねて表示し、クロスフェードもできます。
- ラックのプリセットに、FXとマクロ、モジュレーターをまとめて保存できます。

つなぐ仕組みにはREAPERのパラメーターモジュレーションを使っています。そのため、ラックを閉じていてもプロジェクトはそのまま動きます。

## デモ

[デモ動画（YouTube）](https://youtu.be/IVIohe_oS_0)（1分41秒）

## 必要なもの

- REAPER 7以降。Windows 11のREAPER 7.86で確認しています（ほかの環境では試していません）。
- [ReaImGui](https://forum.cockos.com/showthread.php?t=250419) 0.10以降（[ReaPack](https://reapack.com/)で導入できます）。
- あると便利: js_ReaScriptAPI（ReaPackにあります）。折りたたんだパネルの名前が、1文字ずつの縦並びではなく横倒しの文字になります。ReaFirのパネルでは、Subtractモードでノイズを覚えさせられます。

プラグイン本体は入っていません。お持ちのプラグインをトラックに足すと、そのパネルが出ます。

## 導入

### ReaPackで入れる

1. REAPERのExtensions > ReaPack > Import repositories...を開き、次のURLを貼ってOKを押します。
   `https://github.com/tobokegao/ToboFXRack/raw/main/index.xml`
2. Extensions > ReaPack > Browse packages...を開き、Filterに`Tobo FX Rack`と入力します。パッケージを右クリックしてInstallを選びます。ReaImGuiがまだなら、同じように`ReaImGui`も選びます。最後にApplyを押します。
3. ReaImGuiを新しく入れたり更新したりしたときは、REAPERを再起動します。

### 手動で入れる

1. [Releases](https://github.com/tobokegao/ToboFXRack/releases/latest)からZIPファイルをダウンロードします。
2. REAPERのOptions > Show REAPER resource path in explorer/finder...を選びます。
3. ZIPの中の`Tobo FX Rack`フォルダーを、開いた場所の`Scripts`フォルダーに入れます。中のファイルは分けずに、まとめて置いてください。
4. Actions > Show action list...でNew action > Load ReaScript...を押し、`Tobo_FX_Rack.lua`を読み込みます。

ラックが使う小さなJSFXは、必要になったときに`Effects/fx_rack_dock`へ自動で入ります。

## はじめかた

画像つきの詳しい使い方と、専用のパネルの一覧は[説明書](docs/manual_ja.md)にあります。

1. Actions > Show action list...を開き、`Tobo_FX_Rack.lua`を検索して実行します。そのあと、FXの入ったトラックを選びます。
2. つまみは上下のドラッグで動かします。Shiftを押しながらだと細かく動き、ダブルクリックで初期値に戻ります。
3. マクロの`+`をつまみへドラッグし、マクロを回します。範囲の変更とつながりの解除は、つまみの右クリックでできます。
4. MODのパネルで種類（LFOなど）を選び、同じように`+`をつまみへドラッグします。
5. ラックの何もない所を右クリックすると、メニューが出ます。拡大率、配色（Light、Dark、REAPERのテーマに合わせる）、折りたたみ、レベルメーター、ステップシーケンサー、トラッカー、ノートゲート、Dynameter、プリセット、ドッキングを選べます。

専用のパネルには、ヘッダーにKnobsボタンがあります。押すと普通のつまみに切り替わり、Graphを押すと戻ります。ヘッダーをダブルクリックすると、パネルを折りたためます。

## 専用のパネルがあるプラグイン

[それぞれのパネルの画像](docs/manual_ja.md#専用のパネル一覧)は説明書にあります。

- **EQ・フィルター**: ReaEQ、Pro-Q 3、Pro-Q 4、Neutron Equalizer、ReEQ、kHs 3-Band EQ、kHs Filter、kHs Ladder Filter、soothe2、soothe3、spiff、Fixate Midrange、TDR Infrasonic、Lindell PEX-500、Disperser、ReaFir
- **ダイナミクス**: ReaComp、ReaLimit、Pro-C 2、Pro-C 3、Pro-L 2、SSL Native Bus Compressor 2、SSL LMC+、TDR Limiter 6、Orange Clip、Vulf Compressor、LA-210、1175 Compressor、Lindell 7X-500、UADx 1176、OTT、DynOne3、Gateway、Neutron 5 Gate、DS-10 Drum Shaper、KiloheartsのCompressor・Limiter・Clipper・Dynamics・Compactor・Gate・Transient Shaper
- **チャンネルストリップ・アンプ**: SSL Native Drumstrip、SSL Native Vocalstrip 2、bx_console SSL 4000 G、bx_console Focusrite SC、Lindell 80 Channel、AmpliTube 5、MODO BASS 2、MixWaveのペダル5種
- **色付け**: Tape Machine、RC-20 Retro Color、PORTA ONE、Little Radiator、Goodhertz Lossy、chipcrusher、NF Obliterate、Airwindows Consolidated
- **リバーブ・ディレイ・モジュレーション**: ReaVerbate、ReaDelay、Cinematic Rooms、Illusion、Little Plate、Mic Room、Megaverb、Valhalla Supermassive、Valhalla FreqEcho、Valhalla Space Modulator、EchoBoy、Little PrimalTap、Space Delay、Triad Chorus、AC Trem、TIME-1
- **ステレオ・ルーティング**: Ozone 11 Imager、Tobo Imager、GoodhertzのMidside MatrixとPanpot、kHs Stereo、kHs Haas、Triple Fader、Channel Mapper-Downmixer、Channel Router、Mid/Side Encoder、Snap Heap
- **修復・メーター**: RX 11の13種、Acoustic Feedback、Goodhertz Loudness、Good Dither、MI7Dynameter、Tobo Dynameter
- **ピッチ・MIDI・楽器**: ReaTune、Graillon 3、Inner Pitch、Melodyne、ReaSamplOmatic5000、ReaSynth、ReaDrum Machine、Serum 2、XO、MIDI Performer、MIDI Arpeggiator、Poly Splitter、Tobo Note Gate、NULL JSFXの6種

パネルは、作者のPCに入っているバージョンに合わせて作っています。プラグインの更新でパラメーターが変わると、名前や値がずれることがあります。その場合もKnobsの表示は使えます。

## 困ったとき

- **「Tobo FX Rack needs ReaImGui 0.10 or later」と出る**: ReaPackでReaImGuiを入れるか更新して、REAPERを再起動してください。
- **パネルの表示がおかしい、つまみが反応しない**: ヘッダーのKnobsを押してください。プラグインの名前とバージョンを知らせてもらえると助かります。
- **APC40 mkIIを使っている**: ラックでAPC40 mkIIのDEVICEセクションを使えます（Ableton Liveモード）。初期状態はオフなので、右クリックのメニューでオンにしてください。

質問や不具合の報告は、プラグインの作者ではなく、このリポジトリの[Issues](https://github.com/tobokegao/ToboFXRack/issues)へお願いします。

## クレジット

- 含まれているほかの作者の成果は、[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)にまとめています。
- マクロ、モジュレーター、ラックの作りは、Ableton LiveとBitwig Studioを参考にしました。モジュレーターの一部の機能は、TouristKillerさんのTK Bit Devicesを参考にしました。コードや画像は含みません。
- Claude（Anthropic）の助けを借りて作りました。

## 商標

製品名はそれぞれの権利者のものです。対応状況や参照先を示すためだけに使っています。TOBO FX RACKは独立したプロジェクトで、各社とは関係がなく、承認も受けていません。

## ライセンス

[GNU Affero General Public License v3.0](LICENSE)
