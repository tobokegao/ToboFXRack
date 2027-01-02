# TOBO FX RACK 説明書

[English](manual.md) ・ [READMEへ戻る](../README_ja.md)

導入の方法は[README](../README_ja.md#導入)にあります。ここでは、ラックの各部分の使い方と、専用パネルのあるプラグインを紹介します。

- [画面の見方](#画面の見方)
- [つまみの操作](#つまみの操作)
- [パネルのヘッダー](#パネルのヘッダー)
- [マクロ](#マクロ)
- [MOD](#mod)
- [ステップシーケンサー](#ステップシーケンサー)
- [トラッカー](#トラッカー)
- [並列のFXとクロスフェード](#並列のfxとクロスフェード)
- [コンテナ](#コンテナ)
- [レベルメーターと測定](#レベルメーターと測定)
- [プリセット](#プリセット)
- [ほかのトラックにつなぐ](#ほかのトラックにつなぐ)
- [そのほかの道具](#そのほかの道具)
- [専用のパネル一覧](#専用のパネル一覧)
  - [EQ・フィルター](#eqフィルター)
  - [ダイナミクス](#ダイナミクス)
  - [チャンネルストリップ・アンプ](#チャンネルストリップアンプ)
  - [色付け](#色付け)
  - [リバーブ・ディレイ・モジュレーション](#リバーブディレイモジュレーション)
  - [ステレオ・ルーティング](#ステレオルーティング)
  - [修復・メーター](#修復メーター)
  - [ピッチ・MIDI・楽器](#ピッチmidi楽器)
- [困ったとき](#困ったとき)

## 画面の見方

ラックには、選んだトラックのFXが左から順に並びます。

<img src="img/whole.png" width="880" alt="ラックの全体">

1. **MACRO**：1つ回すだけで複数のつまみを動かせるつまみです。8個か16個使えます。
2. **MOD**：LFOなど、つまみを自動で動かす仕組みです。1トラックに4つ使えます。
3. **FXのパネル**：FXごとに1枚です。専用のパネルがあるプラグインは、グラフやボタンも付きます。
4. **レベルメーター**：そのFXを通ったあとの音量です。メニューから足せます。
5. **OUT**：トラックの最後の音量です。

何もない所を右クリックすると、ラック全体のメニューが出ます。拡大率は1倍、1.25倍、1.5倍、2倍から選べます。「Dark colours」を選ぶと、REAPER 7の標準テーマに合う濃い灰色の配色になります。「Light colours」で元に戻ります。「Colours of the REAPER theme」を選ぶと、ラックの背景が使用中のテーマの色になり、パネルもそれに合う明るい色か濃い色になります。テーマを変えると、ラックの色も変わります。選んだ配色は、次にラックを開いたときも使われます。

<img src="img/dark.png" width="752" alt="濃い配色のラック">

ラックの操作は、REAPERの「元に戻す」で1つずつ戻せます。スペースキーでの再生と停止も、ラックを操作している最中にそのまま使えます。

## つまみの操作

<img src="img/plain.png" width="236" alt="普通のつまみのパネル">

| 操作 | 動き |
|---|---|
| 上下にドラッグ | 値を変える |
| Shiftを押しながらドラッグ | 細かく変える |
| ダブルクリック | 初期値に戻す |
| 右クリック（つながったつまみ） | 範囲や動き方を変える、つながりを外す |
| 右クリック（つながっていないつまみ） | マクロやMODを選んでつなぐ |
| 名前をドラッグして別のつまみへ | つまみの場所を入れ替える |

オレンジの弧は、マクロやMODで動く範囲です。濃い所が今の値、薄い所が範囲の全体です。

専用のパネルがないプラグインは、つまみが8個ずつ並びます。右上の三角で次の8個に切り替えます。

## パネルのヘッダー

- **電源のマーク**：FXをオン・オフします。
- **Preset**：プリセットを選びます。プリセットのあるFXだけに出ます。
- **三本線のボタン**：モードや品質など、選択式の設定が全部並びます。
- **Knobs / Graph**：専用のパネルと、普通のつまみを切り替えます。
- **ダブルクリック**：パネルを細く折りたたみます。もう一度ダブルクリックすると開きます。
- **右クリック**：パラメーターの一覧が開きます。

<img src="img/fold.png" width="880" alt="折りたたんだパネル">

パラメーターの一覧では、つまみとして出す項目を選んだり、名前で探したりできます。Listenを押して音を鳴らすと、触らなくても動いている項目（メーターなど）にオレンジの点が付きます。

MACROのヘッダーのFoldを押すと、ラック全体が折りたたまれます。

## マクロ

MACROのつまみの右下にある`+`を、動かしたいつまみへドラッグするとつながります。1つのマクロに、いくつでもつなげます。

**つないだあとの範囲**は、つながったつまみを右クリックして決めます。

- **On / Off**：つながりを一時的に止めます。範囲の設定は残ります。
- **at 0 % / at the top**：マクロが0%のときと100%のときの値です。
- **Mod**：つまみの位置から上へ動きます。
- **Mod +-**：つまみの位置を中心に、上下へ動きます。
- **Remote**：マクロだけで動きます。つまみは手で回せなくなります。
- **Add curve**：つながりにカーブを付けます。
- **Unlink**：つながりを外します。

### つながりのカーブ

<img src="img/link_curve.png" width="315" alt="つながりのカーブ">

カーブを付けると、つながりごとに動き方を変えられます。たとえば1つのマクロで、フィルターは最初から開き、リバーブは後半だけ上がるようにできます。

何もない所を押すと点が増え（最大8個）、点を右クリックすると消えます。点と点の間の小さな丸をドラッグすると、線が曲がります。下のボタンから、用意された形も選べます。カーブは1トラックに16本まで使えます。

### つながりの一覧

<img src="img/link_list.png" width="528" alt="つながりの一覧">

MODのヘッダーの**Links**を押すと、トラックのつながりが全部並びます。オン・オフ、範囲の変更、カーブの追加、取り外し（x）がここでできます。

**Learn**は、プラグインの画面にしかない項目をつなぐときに使います。Learnを押し、使うマクロの`+`を押してから、プラグインの画面でつなぎたい項目を動かします。

<img src="img/macro_var.png" width="329" alt="マクロとVarの列">

- **16**：マクロを16個に増やします。
- **Rand**：全部のマクロをランダムな値にします。
- **Var**：マクロの値の組を保存する列が開きます。`+ Save`で今の値を保存し、名前を押すと呼び出します。右クリックで上書き、名前の変更、削除ができます。

マクロを右クリックすると、そのマクロだけをVarの呼び出しやRandの対象から外せます。「Its link...」では、マクロ自体をMODやほかのマクロにつなげます。

マクロやMODにポインターを重ねると、それで動くパネルとつまみがオレンジになります。

## MOD

MODの左にある4つのマスが、4つのモジュレーターです。マスを選んで、右側の一覧から種類を選びます。マスの右下にある`+`をつまみへドラッグすると、つながります。範囲の決め方はマクロと同じです。

つまみを右クリックして「New modulator」から種類を選ぶと、空いているマスに新しいMODができて、そのつまみにつながります。

MODの編集画面のつまみにも、ほかのMODやマクロをつなげます。だんだん速くなるLFOなどが作れます。輪のようになるつながりは作れません。MODの種類を変えると、そのMODのつまみへのつながりは外れます。

速さは、周波数（Hz）と拍（Beat）のどちらかで決めます。Beatにすると、曲のテンポに合います。

マスを右クリックすると、その動きをMIDIのCCとして送れます。

ヘッダーには、ほかに2つのボタンがあります。

- **Preset**：選んだMODの設定に名前を付けて保存し、ほかのプロジェクトでも呼び出せます。つながりは保存されません。
- **Note FX**：オンにすると、アルペジエーターなどのノートFXを通ったあとの音符をMODが受け取ります。オフのときは、トラックに入ってきた音符をそのまま受け取ります。

### LFO

<img src="img/mod_lfo.png" width="290" alt="MODの画面: lfo">

同じ波を繰り返します。波の形は7種類です。Depthで揺れの大きさ、Phaseで始まりの位置、Smoothで滑らかさを変えます。

<img src="img/mod_lfo_more.png" width="290" alt="MODの画面: lfo more"> <img src="img/mod_lfo_2nd.png" width="290" alt="MODの画面: lfo 2nd">

<img src="img/mod_lfo_time.png" width="290" alt="MODの画面: lfo time">

- **More**：波の形を曲げるShape、階段状にするSteps、ゆらぎを足すJitter、全体を上下させるOffsetがあります。Holdは今の値で止めます。Rは波を頭から始めます。音符（Note）、音の立ち上がり（Ons）、マクロ（Mac）で頭から始めることもできます。
- **2nd**：2つ目の波を、足す、引く、掛けるなどの方法で重ねます。
- **Time**：Swingは波を1つおきに遅らせて、ハネたリズムにします。Delayは動き始めるまでの時間、Fade-inは揺れが最大になるまでの時間です。どちらもStart atで選んだきっかけから数えます。Offのときは再生の開始から数えます。遅れてかかるビブラートには、つながりのMod +-が合います。

### Follow

<img src="img/mod_follow.png" width="290" alt="MODの画面: follow">

音量に合わせて動きます。聞く音は、このトラックの音（1/2）、サイドチェイン（3/4）、ほかのトラック（Track）から選べます。Trackを選ぶと、必要なセンドも自動で作られます。

Duckを押すと動きが逆になり、音が大きいほど値が下がります。キックが鳴ったときだけリバーブを下げる、といった使い方ができます。

### Step

<img src="img/mod_step.png" width="290" alt="MODの画面: step"> <img src="img/mod_step_more.png" width="290" alt="MODの画面: step more">

棒の並びを順に再生します。棒の上をドラッグして高さを描きます。Stepsで1〜64ステップに設定でき、Randomizeでランダムな並びを作れます。Swingは1つおきのステップを遅らせます。

Moreでは、進む向き（前、後ろ、往復、ランダム）と、最初のステップに戻るきっかけを選べます。

### ADSR

<img src="img/mod_adsr.png" width="290" alt="MODの画面: adsr">

きっかけが来るたびに、1回だけ動きます。線の上の点をドラッグして、時間と高さを変えます。区間の真ん中の小さな点で、曲がり方が変わります。

きっかけは、音符（Note）、音の立ち上がり（Onset）、拍（Beat）、マクロ（Macro）から選べます。

### Random

<img src="img/mod_random.png" width="290" alt="MODの画面: random">

ランダムな値を出します。S&Hは値が飛び、Wanderは滑らかに動きます。Repは再生するたびに同じ動きになり、Seedで動きの種類を変えられます。Freeは毎回変わります。

### MIDI

<img src="img/mod_midi.png" width="290" alt="MODの画面: midi">

MIDIの値で動きます。音符の強さ（Vel）、音の高さ（Key）、CC、ピッチベンド（PB）、アフタータッチ（AT）を選べます。Rndは音符ごとにランダムな値、Incは音符ごとに1段ずつ進む値です。CCは、Learnを押してからコントローラーを動かすと、番号を覚えます。

### Shape

<img src="img/mod_shape.png" width="290" alt="MODの画面: shape">

自分で形を描きます。何もない所を押すと点が増え、右クリックで消えます。点は最大16個です。点は横に1/16ずつ吸い付きます。Shiftを押しながら動かすと吸い付きません。

Loopは繰り返し、1-shotはきっかけごとに1回、Manualは位置を自分で動かします。Shapesから、三角や階段などの形を呼び出せます。

### Math

<img src="img/mod_math.png" width="290" alt="MODの画面: math">

2つの値を計算して、新しい動きを作ります。マクロとほかのMODを選び、掛ける、足す、引く、小さいほう、大きいほう、平均から計算を選びます。たとえばLFOとマクロを掛けると、マクロがLFOの深さになります。

## ステップシーケンサー

メニューの「Add step sequencer」で足します。楽器の前に入り、16ステップ×8行のマス目で音符を鳴らします。

<img src="img/seq.png" width="352" alt="ステップシーケンサー">

- マスを押すと音符が入ります。続けてドラッグすると、まとめて入ります。もう一度押すと消えます。
- 左の音の名前を上下にドラッグすると、鳴らす音が変わります。
- 下のVELで、選んだ行の強さ（ベロシティ）を変えます。
- **A〜D**：4つのパターンを切り替えます。
- **st**はステップ数、**Sw**はスウィング、**Gt**は音の長さです。上下にドラッグして変えます。
- **PT**：Playtimeのクリップに合わせて動かします。Playtimeを使うときだけの機能です。
- **To item**：並びをMIDIアイテムに書き出します。

## トラッカー

メニューの「Add tracker」で足します。弾いた音を、表に書いた順番で変えながら鳴らします。TOBO SAMPLERのARP TABLEと同じ仕組みです。

<img src="img/tracker.png" width="658" alt="トラッカー">

- 左の32個の番号で表を選びます。1つの表に16行あります。
- **VOL**は音量、**TSP**は音の高さ（半音単位）です。数字を上下にドラッグして変えます。右クリックで消えます。
- **CMD 1 / CMD 2**の文字を押すと、命令の一覧が出ます。
- **ROWS**：行の進み方です。Stepは決まった速さ、Ticksは細かい刻み、Noteは1音ごとに1行進みます。
- **M1 / M2**：命令Mで出した値です。`+`をつまみへドラッグすると、表の行に合わせてつまみが動きます。

| 命令 | 動き | 命令 | 動き |
|---|---|---|---|
| A | 別の表へ移る | L | 前の音から滑らせる |
| B | ときどき別の行へ飛ぶ | M | 値をM1・M2へ出す |
| C | 和音を順に鳴らす | O | 左右の位置 |
| D | 遅らせて鳴らす | P | 音の高さを曲げる |
| E | 音量を変化させる | R | もう一度鳴らす |
| H | 別の行へ飛ぶ | V | ビブラート |
| K | 音を止める | Z | 直前の命令をランダムに変える |

ポインターをマスに重ねると、その命令の意味が下に出ます。

## 並列のFXとクロスフェード

REAPERのFXチェーンで並列（Run in parallel）にしたFXは、ラックでは同じ場所に重なります。左の点を押すか、マウスホイールで切り替えます。

<img src="img/crossfade.png" width="288" alt="クロスフェードの棒">

左のすき間を右クリックして「Crossfade」をオンにすると、青い棒が出ます。棒の丸を上下に動かすと、並列のFXが順に切り替わります。棒にもマクロやMODの`+`をつなげます。

<img src="img/zones.png" width="447" alt="クロスフェードの範囲">

右クリックのメニューで「Zones per branch」を選ぶと、FXごとに鳴る範囲と、重なり具合を決められます。

クロスフェードをオンにすると、並列のFXは1つずつコンテナに入ります。オフにすると元に戻ります。

## コンテナ

コンテナのパネルには、中のFXの名前が並びます。名前の横の三角を押すと、中のFXが右に開きます。中のFXも、外のFXと同じように操作できます。

<img src="img/container.png" width="880" alt="開いたコンテナ">

## レベルメーターと測定

メニューの「Add level meters」で、それぞれのFXを通ったあとの音量が出ます。コンプレッサーの専用パネルでは、入力と出力の音量もグラフに重なります。

パネルによっては、Spectrum、Reduction、Scope、Meterなどのボタンがあります。押すと、測るための小さなJSFXがそのFXの前後に入ります。音は変わりません。もう一度押すと外れます。

並列のFXやコンテナの中では、音が変わるおそれがあるため、測るためのJSFXは入りません。

## プリセット

メニューの「Save rack preset...」で、トラックのFXとマクロ、MODをまとめて保存します。

保存したものは「Rack presets」から使います。

- **Insert as a new track**：新しいトラックとして足します。
- **Load onto this track**：今のトラックのFXと入れ替えます。

中身はREAPERのトラックテンプレートなので、REAPERのTrack Templatesからも使えます。

## ほかのトラックにつなぐ

マクロやMODを、ほかのトラックのつまみにもつなげます。Learnを押し、使う`+`を押してから、ほかのトラックのプラグインの画面で項目を動かします。

つながりは、メニューの「Links from this track to other tracks」で確かめられます。外すときもここから選びます。

録音待機中のトラックなどでタイミングがずれるときは、ラックのメニューで「a send (exact when armed)」を選んでください。

## そのほかの道具

メニューから、次の2つも足せます。

- **Add note gate**：確率や、拍の中の範囲で、通す音符を選びます。
- **Add Dynameter**：ピークとラウドネスの差（PSR）と、ラウドネスを測ります。

## 専用のパネル一覧

次のプラグインには専用のパネルがあります。「ラックに入っています」と書いたもの以外、プラグイン本体は付いていません。

画像は、足した直後か、音を鳴らしている状態です。ヘッダーの色は、並ぶ順番で変わります。

### EQ・フィルター

**ReaEQ**：カーブの上の点をドラッグして、周波数と音量を変えます。マウスホイールで幅が変わります。選んだバンドの種類と値は右側に出ます。

<img src="img/p_c23.png" width="374" alt="ReaEQ">

**Pro-Q 4**：バンドの点とカーブをラックの中で操作できます。フィルターの形も一覧から選べます。

<img src="img/p_c24.png" width="374" alt="Pro-Q 4">

**Pro-Q 3**：Pro-Q 4と同じ操作です。

<img src="img/p_c25.png" width="374" alt="Pro-Q 3">

**ReaFir**：EQ、ゲート、コンプレッサー、減算の線を直接描きます。Spectrumを押すと、入力と出力のスペクトルが重なります。

<img src="img/p_rfi.png" width="566" alt="ReaFir">

**soothe2**：感度のカーブを動かせます。Reductionを押すと、削っている帯域が出ます。

<img src="img/p_c26.png" width="458" alt="soothe2">

**soothe3**：感度のカーブと主なつまみ、モードの一覧です。Reductionで削っている帯域が出ます。

<img src="img/p_c27.png" width="458" alt="soothe3">

**TDR Infrasonic**：低域を切るカーブを表示します。Analyzerで低い音の成分が出ます。

<img src="img/p_is.png" width="412" alt="TDR Infrasonic">

**Lindell PEX-500**：低域と高域のブーストとカットを、本体と同じまとまりで並べています。

<img src="img/p_pex.png" width="374" alt="Lindell PEX-500">

**Disperser**：位相を回す帯域をカーブで表示し、量と鋭さを変えられます。

<img src="img/p_disp.png" width="346" alt="Disperser">

### ダイナミクス

**Pro-C 3**：音量の履歴に、しきい値の点線とゲインリダクション（オレンジ）を重ねます。

<img src="img/p_c1.png" width="434" alt="Pro-C 3">

**Pro-C 2**：Pro-C 3と同じ形の表示です。

<img src="img/p_c2.png" width="434" alt="Pro-C 2">

**ReaComp**：音量の履歴、しきい値、ゲインリダクションのグラフと、主なつまみです。

<img src="img/p_c17.png" width="434" alt="ReaComp">

**SSL Native Bus Compressor 2**：ゲインリダクションの履歴と、レシオ、サイドチェインのフィルターなどを並べています。

<img src="img/p_c3.png" width="400" alt="SSL Native Bus Compressor 2">

**TDR Limiter 6**：コンプ、クリッパー、リミッターの主なつまみをまとめています。

<img src="img/p_c4.png" width="400" alt="TDR Limiter 6">

**Pro-L 2**：リミッターで抑えた量の履歴と、Style、True Peakの切り替えです。

<img src="img/p_c5.png" width="434" alt="Pro-L 2">

**Orange Clip**：クリップした量の履歴と、マルチバンドの切り替えです。

<img src="img/p_c6.png" width="400" alt="Orange Clip">

**Vulf Compressor**：コンプに加えて、WowとLo-Fiもまとめて操作できます。

<img src="img/p_c7.png" width="400" alt="Vulf Compressor">

**LA-210**：コンプ、クリップ、テープの量と、かける順番を選べます。

<img src="img/p_c8.png" width="400" alt="LA-210">

**ReaLimit**：本体と同じ配色で、しきい値と上限の線を出します。

<img src="img/p_c18.png" width="434" alt="ReaLimit">

**1175 Compressor**：音量の履歴と、レシオの選択です。

<img src="img/p_c19.png" width="400" alt="1175 Compressor">

**Lindell 7X-500**：入力、出力、混ぜる量と、アタックやレシオの切り替えです。

<img src="img/p_x7.png" width="374" alt="Lindell 7X-500">

**UADx 1176**：入出力のメーターを付けられます。レシオは4種類と全押しから選べます。

<img src="img/p_u76.png" width="384" alt="UADx 1176">

**SSL LMC+**：つぶす量を1つのつまみで決め、入出力のメーターで確かめられます。

<img src="img/p_lmc.png" width="492" alt="SSL LMC+">

**OTT**：3つの帯域が、どこから持ち上がり、どこから抑えられるかを表示します。Meterで今の音量が重なります。

<img src="img/p_ott.png" width="548" alt="OTT">

**DynOne3**：5つの帯域のつまみを横に並べています。

<img src="img/p_d13.png" width="880" alt="DynOne3">

**Gateway**：ノイズゲート、EQ、アンプのモデル、IRの状態を1枚で確かめられます。

<img src="img/p_gw.png" width="358" alt="Gateway">

**Neutron 5 Gate**：開く音量と閉じる音量を、音量の表示の横で合わせられます。

<img src="img/p_ng5.png" width="634" alt="Neutron 5 Gate">

**DS-10 Drum Shaper**：アタックと余韻、キック・スネア・バスのつまみと、入出力のメーターです。

<img src="img/p_ds10.png" width="254" alt="DS-10 Drum Shaper">

**kHs Compressor**：音量の履歴と、5つのつまみです。

<img src="img/p_c9.png" width="434" alt="kHs Compressor">

**kHs Limiter**：抑えた量の履歴と、4つのつまみです。

<img src="img/p_c10.png" width="400" alt="kHs Limiter">

**kHs Clipper**：クリップした量の履歴と、4つのつまみです。

<img src="img/p_c11.png" width="400" alt="kHs Clipper">

**kHs Dynamics**：下と上の2本のしきい値を点線で表示します。

<img src="img/p_c12.png" width="400" alt="kHs Dynamics">

**kHs Compactor**：しきい値、範囲、ステレオの連動、モードです。

<img src="img/p_c13.png" width="400" alt="kHs Compactor">

**kHs Gate**：開閉のしきい値を点線で表示します。Look-aheadとFlipも切り替えられます。

<img src="img/p_c14.png" width="434" alt="kHs Gate">

**kHs Transient Shaper**：アタック、余韻、ポンプ感を変えたときの音量の変化を履歴に出します。

<img src="img/p_c15.png" width="400" alt="kHs Transient Shaper">

### チャンネルストリップ・アンプ

**SSL Native Drumstrip**：5つの処理を区画ごとに表示します。区画は電源のマークでオン・オフし、三角で折りたためます。下の段は処理の順番です。

<img src="img/p_ds.png" width="722" alt="SSL Native Drumstrip">

**SSL Native Vocalstrip 2**：De-esser、De-ploser、EQ、Companderを並べています。Measure GRでゲインリダクションが出ます。

<img src="img/p_vs.png" width="874" alt="SSL Native Vocalstrip 2">

**bx_console SSL 4000 G**：フィルター、コンプ、エキスパンダー、EQ、出力を1枚に並べています。

<img src="img/p_g4.png" width="776" alt="bx_console SSL 4000 G">

**bx_console Focusrite SC**：コンプ、De-ess、ゲート、フィルター、EQを1枚に並べています。

<img src="img/p_fsc.png" width="880" alt="bx_console Focusrite SC">

**Lindell 80 Channel**：プリアンプ、EQ、フィルター、コンプ、ゲートを1枚に並べています。

<img src="img/p_l8.png" width="838" alt="Lindell 80 Channel">

**AmpliTube 5**：使っているアンプとキャビネットの名前、アンプの主なつまみを表示します。

<img src="img/p_at5.png" width="452" alt="AmpliTube 5">

**MODO BASS 2**：ベースの種類、奏法、ピックアップ、弦、エフェクトの状態を読み取って表示します。

<img src="img/p_modo.png" width="452" alt="MODO BASS 2">

**MixWave Benson Germanium Boost**：ブースト、前後のフィルター、入出力のメーターです。

<img src="img/p_mwb.png" width="390" alt="MixWave Benson Germanium Boost">

**MixWave Benson Germanium Fuzz**：ファズ、前後のフィルター、入出力のメーターです。

<img src="img/p_mwf.png" width="390" alt="MixWave Benson Germanium Fuzz">

**MixWave 1981 DRV**：歪み、前後のフィルター、入出力のメーターです。

<img src="img/p_mwd.png" width="390" alt="MixWave 1981 DRV">

**MixWave EHX Big Muff**：本体のつまみと機種の選択、前後のフィルターです。

<img src="img/p_mwm.png" width="430" alt="MixWave EHX Big Muff">

**MixWave EHX Small Clone**：コーラスの速さと深さ、前後のフィルターです。

<img src="img/p_mwc.png" width="390" alt="MixWave EHX Small Clone">

### 色付け

**Tape Machine**：録音側と再生側を調整でき、テープの種類と速さを選べます。

<img src="img/p_tm.png" width="496" alt="Tape Machine">

**PORTA ONE**：録音側と再生側を調整でき、テープの種類を選べます。

<img src="img/p_po.png" width="456" alt="PORTA ONE">

**RC-20 Retro Color**：かかり具合を1つのつまみで変えられます。使っているモジュールの量も並びます。

<img src="img/p_rc20.png" width="388" alt="RC-20 Retro Color">

**Little Radiator**：HeatとMixの2つのつまみと、NoiseとBiasの切り替えです。

<img src="img/p_lrad.png" width="180" alt="Little Radiator">

**Goodhertz Lossy**：圧縮音源のような劣化と、フィルター、残響を区画ごとに操作できます。

<img src="img/p_lossy.png" width="484" alt="Goodhertz Lossy">

**chipcrusher**：DAC、コンプ、ゲート、ディレイ、ノイズ、キャビネットを並べ、使っていない区画は薄くします。

<img src="img/p_cc.png" width="820" alt="chipcrusher">

**NF Obliterate**：歪み、2つのフィルター、モーフ、LFO、エンベロープを区画ごとに折りたためます。

<img src="img/p_nfo.png" width="880" alt="NF Obliterate">

**Airwindows Consolidated**：数百種類のエフェクトを分類から選べます。つまみの名前と説明文も、選んだエフェクトに合わせて変わります。

<img src="img/p_aw.png" width="296" alt="Airwindows Consolidated">

### リバーブ・ディレイ・モジュレーション

**ReaVerbate**：広さ、減衰、通す帯域を図で表示します。

<img src="img/p_rvb.png" width="374" alt="ReaVerbate">

**ReaDelay**：タップごとの遅れと音量を図で表示します。タップごとに切り替えて操作できます。

<img src="img/p_rd.png" width="598" alt="ReaDelay">

**Cinematic Rooms**：反射と残響のフィルターをカーブで表示します。

<img src="img/p_cr.png" width="374" alt="Cinematic Rooms">

**Illusion**：残響が減っていく様子を、周波数ごとの色で表示します。

<img src="img/p_il.png" width="374" alt="Illusion">

**Valhalla Supermassive**：本体に合わせた配色で、DelayとWarpを大きく置いています。

<img src="img/p_sm.png" width="340" alt="Valhalla Supermassive">

**Little Plate**：残響の長さを大きなダイヤルで決めます。

<img src="img/p_lp.png" width="236" alt="Little Plate">

**Megaverb**：残響の形、フィルター、Lo-Fi、ゲートを本体と同じ並びで操作できます。

<img src="img/p_mv.png" width="358" alt="Megaverb">

**Mic Room**：元のマイクと、似せたいマイクの種類を選べます。

<img src="img/p_mr.png" width="330" alt="Mic Room">

**Valhalla FreqEcho**：周波数シフトの量を、中央の大きなつまみで操作できます。

<img src="img/p_fe.png" width="360" alt="Valhalla FreqEcho">

**Valhalla Space Modulator**：5色のつまみと、選んだモードの説明を表示します。

<img src="img/p_vm.png" width="300" alt="Valhalla Space Modulator">

**EchoBoy**：エコーの長さ、グルーヴ、テープなどの種類を選べます。

<img src="img/p_eb.png" width="414" alt="EchoBoy">

**Little PrimalTap**：本体に合わせた配色で、時間、倍率、3本のフェーダーを置いています。

<img src="img/p_pt.png" width="352" alt="Little PrimalTap">

**Space Delay**：3つのヘッドの遅れと左右の位置、エコー、リバーブ、テープの状態です。

<img src="img/p_sd.png" width="640" alt="Space Delay">

**Triad Chorus**：3つのボイスを1つずつオン・オフし、速さと位相を変えられます。

<img src="img/p_tch.png" width="386" alt="Triad Chorus">

**AC Trem**：揺れの形を波で表示します。リバーブとの順番も選べます。

<img src="img/p_act.png" width="480" alt="AC Trem">

**NULL Spectral Freeze**：Freezeを押すと、その瞬間の音が伸び続けます。

<img src="img/p_nfz.png" width="220" alt="NULL Spectral Freeze">

**NULL Step FX**：16のマスに効果を置きます。Generateで並びを自動で作れます。

<img src="img/p_nsf.png" width="584" alt="NULL Step FX">

**TIME-1**：再生位置を動かすカーブを表示し、16のパターンを選べます。

<img src="img/p_t1.png" width="610" alt="TIME-1">

**Time Adjustment Delay**：ミリ秒とサンプル数でずらし、合計を表示します。

<img src="img/p_tadj.png" width="280" alt="Time Adjustment Delay">

### ステレオ・ルーティング

**Tobo Imager**：4つまでの帯域の広がりを変えられます。Scopeで左右の広がりと相関が出ます。

<img src="img/p_ti.png" width="442" alt="Tobo Imager">

**Ozone 11 Imager**：帯域ごとの広がりを、縦のフェーダーで変えられます。

<img src="img/p_oz.png" width="508" alt="Ozone 11 Imager">

**kHs Stereo**：Midの量、広がり、左右の位置です。

<img src="img/p_ks.png" width="196" alt="kHs Stereo">

**kHs Haas**：遅らせる時間と、遅らせる側を決めます。

<img src="img/p_kh.png" width="140" alt="kHs Haas">

**Midside Matrix**：Mid（中央）とSide（左右の差）のフェーダーと、入出力の形式の切り替えです。

<img src="img/p_mm.png" width="220" alt="Midside Matrix">

**Panpot**：音量差、時間差、周波数、位相の4つの方法で、左右の位置を決められます。

<img src="img/p_pp.png" width="196" alt="Panpot">

**Triple Fader**：3本のフェーダーと、それぞれの範囲です。合計の音量も表示します。

<img src="img/p_tfd.png" width="254" alt="Triple Fader">

**Channel Mapper-Downmixer**：入力と出力のつながりを、マス目を押して変えられます。

<img src="img/p_cmap.png" width="338" alt="Channel Mapper-Downmixer">

**Channel Router**：入力と出力のチャンネルと、極性を選べます。

<img src="img/p_prt.png" width="300" alt="Channel Router">

**Mid/Side Encoder**：Mid（中央）とSide（左右の差）に分けます。元に戻すデコーダーもここから足せます。

<img src="img/p_mse.png" width="176" alt="Mid/Side Encoder">

**Snap Heap**：8つのマクロと、7本のレーンの音量と混ぜる量です。

<img src="img/p_shp.png" width="546" alt="Snap Heap">

### 修復・メーター

**RX 11 De-click**：感度と、処理の種類を選べます。

<img src="img/p_dc.png" width="192" alt="RX 11 De-click">

**RX 11 Mouth De-click**：口の小さなノイズを取る感度です。

<img src="img/p_mdc.png" width="180" alt="RX 11 Mouth De-click">

**RX 11 De-clip**：割れた音を直すしきい値と品質です。

<img src="img/p_dclp.png" width="314" alt="RX 11 De-clip">

**RX 11 De-crackle**：強さと品質です。

<img src="img/p_dcr.png" width="180" alt="RX 11 De-crackle">

**RX 11 De-hum**：ハムを学習して消すか、変化に合わせて消すかを選べます。

<img src="img/p_dhum.png" width="278" alt="RX 11 De-hum">

**RX 11 De-ess**：しきい値、周波数、方式です。

<img src="img/p_des.png" width="250" alt="RX 11 De-ess">

**RX 11 De-plosive**：息の当たった低い音を抑えます。

<img src="img/p_dpl.png" width="152" alt="RX 11 De-plosive">

**RX 11 De-reverb**：残響を減らす量と、帯域ごとの強さです。

<img src="img/p_drv.png" width="338" alt="RX 11 De-reverb">

**RX 11 Breath Control**：息（ブレス）の目標音量と感度です。

<img src="img/p_brc.png" width="180" alt="RX 11 Breath Control">

**RX 11 Voice De-noise**：6つの点で、帯域ごとのしきい値を動かせます。

<img src="img/p_vdn.png" width="458" alt="RX 11 Voice De-noise">

**RX 11 Spectral De-noise**：ノイズの学習、しきい値、減らす量です。

<img src="img/p_sdn.png" width="388" alt="RX 11 Spectral De-noise">

**RX 11 Guitar De-noise**：アンプ、弦のきしみ、ピックの3種類の雑音を別々に減らします。

<img src="img/p_gdn.png" width="398" alt="RX 11 Guitar De-noise">

**RX 11 Dialogue Isolate**：声、残響、雑音の音量を別々に変えられます。

<img src="img/p_dis.png" width="312" alt="RX 11 Dialogue Isolate">

**Acoustic Feedback**：フィードバックの量と混ぜる量です。

<img src="img/p_afb.png" width="176" alt="Acoustic Feedback">

**Goodhertz Loudness**：目標のラウドネスと、Meterで測った値の推移です。

<img src="img/p_gld.png" width="482" alt="Goodhertz Loudness">

**Good Dither**：ビット数とディザーの種類です。Meterで使っているビットが出ます。

<img src="img/p_gdt.png" width="240" alt="Good Dither">

**MI7Dynameter**：ピークとラウドネスの差（PSR）の推移を表示します。

<img src="img/p_dym.png" width="648" alt="MI7Dynameter">

**Tobo Dynameter**：PSR、PLR、ラウドネスをまとめて測ります。ラックに入っています。

<img src="img/p_tdy.png" width="854" alt="Tobo Dynameter">

**NULL Null Test**：2つの音の差だけを聞けます。

<img src="img/p_nnt.png" width="340" alt="NULL Null Test">

**NULL Test Signal**：サイン波、スイープ、ノイズなどの試験用の音を出します。

<img src="img/p_nts.png" width="390" alt="NULL Test Signal">

### ピッチ・MIDI・楽器

**ReaTune**：効果の量と、Detectで今の音程を表示します。

<img src="img/p_rtn.png" width="250" alt="ReaTune">

**Graillon 3**：ピッチの移動、補正、音を足す機能を並べ、使う音階を鍵盤で選べます。

<img src="img/p_gr.png" width="880" alt="Graillon 3">

**Inner Pitch**：ピッチ、フォルマント、帯域ごとの音量、ディレイです。

<img src="img/p_ip.png" width="618" alt="Inner Pitch">

**ReaSamplOmatic5000**：サンプルの波形と、再生する範囲、エンベロープ、鳴らす音域です。

<img src="img/p_rs.png" width="816" alt="ReaSamplOmatic5000">

**ReaSynth**：エンベロープの形と、波形を混ぜる量です。

<img src="img/p_rsy.png" width="456" alt="ReaSynth">

**Serum 2**：8つのマクロ、オシレーター、フィルター、エンベロープの主なつまみです。

<img src="img/p_sr.png" width="780" alt="Serum 2">

**XO**：8つの音のミュート、ソロ、音量、音程、長さです。

<img src="img/p_xo.png" width="792" alt="XO">

**MIDI Arpeggiator**：鳴る順番を図で表示します。

<img src="img/p_arp.png" width="608" alt="MIDI Arpeggiator">

**MIDI Performer**：4列の振り分けと、通すMIDIの種類を選べます。

<img src="img/p_mpf.png" width="434" alt="MIDI Performer">

**NULL Scale**：選んだ音階に音を合わせます。

<img src="img/p_nsc.png" width="360" alt="NULL Scale">

**NULL Humanize**：タイミングと強さに少しばらつきを付けます。

<img src="img/p_nhu.png" width="380" alt="NULL Humanize">

**Tobo Note Gate**：確率や、拍の中の範囲で、通す音符を選びます。ラックに入っています。

<img src="img/p_ng.png" width="478" alt="Tobo Note Gate">

## 困ったとき

**ラックに何も出ない**：FXの入ったトラックを選んでください。

**パネルの名前や値がおかしい**：プラグインのバージョンが違うと、ずれることがあります。Knobsを押すと、普通のつまみで操作できます。

**「Offline」と出る**：そのFXはREAPERでオフラインになっています。オンラインに戻すと、元のパネルに戻ります。

**切ったFXの値が変わらない**：VST3の一部は、オフの間は値の変更を受け付けません。電源のマークでオンにしてから変えてください。

**ラックを閉じても動きが続く**：つながりはREAPERの機能で動くため、ラックを閉じても続きます。止めるときは、つまみの右クリックからUnlinkを選んでください。

不具合の報告は[Issues](https://github.com/tobokegao/ToboFXRack/issues)へお願いします。
