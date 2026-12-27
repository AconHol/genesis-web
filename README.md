# GENESIS · 创生　第八版

[在线播放](https://demo.aconhol.xyz/projects/genesis/) · [下载离线版](https://github.com/AconHol/genesis-web/releases/download/v8.0.0/GENESIS-VIII-Release.zip) · [发布说明](https://github.com/AconHol/genesis-web/releases/tag/v8.0.0) · [验证记录](checks/说明.md)

![第六幕 · 光核坠入湖心，生命之树迎来日出](docs/genesis.webp)

GENESIS-VIII.html 是一部 3 分钟、6 幕的 WebGPU 演出，含 WebAssembly 实时合成的立体声音乐。完整离线 HTML 为 **63,005 字节**，按 64,000 字节的上限计算，剩余 **995 字节**。相较第七版的 58,884 字节增加了 4,121 字节。两版使用同一个合成器和同一份乐谱。

## 观看方法

解压发布包后，用开启硬件加速并支持 WebGPU 和 AudioWorklet 的桌面浏览器打开 GENESIS-VIII.html。加载动画结束后，点播放。首次直接跳到后段时需要等待合成器生成此前的音乐。作品包含快速运动和明暗闪变。

| 操作 | 按键 |
|---|---|
| 播放、暂停 | 空格 |
| 全屏、静音 | F、M |
| 按幕跳转 | 1 至 6 |
| 前后跳 5 秒 | 左右方向键 |
| 切到上一幕或下一幕 | Shift 加左右方向键 |
| 回到开头 | Home |

移动鼠标可调出时间轴。默认渲染分辨率为 1920 × 900，另有 1280 × 600、2560 × 1200 和 3840 × 1800。若设备负载较高，可在播放栏降低画质。

## 画面

- 第一、二幕的生命核心加入折射纹路，星鳐的鳍面有随音乐变化的光纹。星系旋臂中可见束状星尘，行星暗面有极光和云间闪光。
- 机械核心使用 4,500 个构件。齿环、金属面板和发电机内壁增加了切槽与细纹。城市基础实例数为 29,302。路面、幕墙、灯带与空中编队随供能状态变化。
- 播放后按 6 可从 02:40 开始看复苏。光核入水，岛面隆起，幼叶展开。根系、主干和粗枝由 421 个高细分部件生成，另有 42,840 个细枝、草叶和叶片实例，包含 650 片早期嫩叶。
- 两岸及岛上共有 7,717 个自然景物部件。蕨叶从卷曲状态展开，蝴蝶从草间飞起，藤蔓从断柱和拱桥上垂落。枝叶与花穗共用弯曲和风力函数。12 片前景花瓣从 172.375 秒开始，每隔 0.25 秒触水，涟漪使用相同落点和时刻。

## 时间与渲染

乐谱在 arrangement.hpp，合成器在 genesis.cpp。作品采用 120 BPM、48 kHz 立体声，总长 8,640,000 个采样帧。每个十六分音符相隔 6,000 个采样帧。music.js 在 Worker 中按需合成音频，由 AudioWorklet 负责输出。主线程按浏览器报告的音频时钟估算当前播放位置，镜头、着色器和音乐事件使用同一时间基准。跳转会重置转场缓存，遇到慢帧时画面跟进当前音乐位置。

主场景保留 RGBA16Float 缓冲和 4 倍 MSAA。WebGPU 渲染包复用城市的阴影、反射和几何绘制命令。宽范围泛光和径向散射在较小的缓冲区汇总，边缘与直接高光在输出分辨率合成。星系收缩时调整粒子采样数量和亮度，细小植物与部分倒影使用较疏的网格索引。

13 个转场按采样位置计算混合权重。两台相机交替刷新，交叠区跳转或遇到长帧时会同时刷新，重叠中段跨十六分音符时也会同时刷新。单个画面层可能沿用上一帧。浏览器提交间隔会受设备和后台负载影响。软件时钟核验不包含显示器和音箱的物理延迟。

## 文件与编码

合成器、界面、脚本和 WGSL 全部在一个 HTML 中。第八版沿用第七版的自适应算术编码器。启动时解码使用约 32 MiB 的临时计数表。外层 HTML 使用 Windows-1252，每四个单字节字符存储 31 位。界面及源码使用 UTF-8。

**请按原始字节复制成品 HTML。** 编辑器自动转码会损坏数据。部署时可通过 HTTPS 提供文件，并发送 `Content-Type: text/html; charset=windows-1252`。直接在本地打开无需设置。

## 从源码重建

在源码包根目录执行。打包时使用 Python 3.13、Node.js 24 和 Zig 0.14.1。使用附带的 genesis.wasm 时只需 Python 和 Node.js。要从 C++ 编译，将第一行换成 `python build.py dist zig`。

~~~powershell
python build.py dist --pack
python verify.py
node timing.cjs
node flight.cjs
~~~

成品位于 dist/GENESIS-VIII.html。SHA256SUMS.txt 包含校验值。verify.py 会重新解码成品并检查合成器、界面、脚本和着色器。timing.cjs 检查起音、相机和换幕点。flight.cjs 检查场景实例、可见时间以及镜头和建筑包围盒之间的距离。

浏览器测试在 Windows 桌面 Chrome 下进行，复测需要 Python 版 Playwright 和 Pillow。下列命令均从源码包根目录运行，结果写入当前目录。checks 目录保存本次测试记录。

~~~powershell
node render.cjs
python tests/validate.py
python tests/worklet.py
python tests/continuous.py
python tests/controls.py
python tests/seeks.py
python tests/replay.py
python tests/replay.py --extra
~~~

render.cjs 生成约 69 MB 的 master.f32，供 worklet.py 核对。将保留的第七版 GENESIS-VII.html 放入 dist 后，还可运行 python tests/sizes.py 比较两版大小，运行 python tests/paired.py 交替测量两版的绘制耗时。

## 部署到 UTF-8 静态站

运行 `python export_web.py`，将生成的 web 目录下的两个文件一起部署到 HTTPS 站点。HTML 启动器会读取同一目录下带有内容哈希的二进制文件。它和离线 HTML 使用完全相同的压缩码流，适用于强制指定 UTF-8 的服务器。离线播放请直接使用 dist 中的 HTML。

封面取自第 174 秒实时渲染的画面。封面和测试记录仅用于展示与验证，不参与播放器运行。
