# TD 6.2：DR1 ADC IP 选项说明

## 1. 适用环境

- FPGA 开发软件：安路 TangDynasty（TD）6.2
- FPGA：DR1M90GEG400
- 开发板：创龙 TLDR1-MiniEVM
- ADC：DR1 芯片内置 12 位 ADC
- 推荐入门输入：EXPORT2 接口上的专用 `VP/VN`

ADC 的基本数据通路如下：

```text
VP/VN 模拟电压 → DR1 内置 ADC → adc_pob[11:0] 数字采样值
```

> [!CAUTION]
> 使用内部 1.2 V 参考、单端模式时，VP 输入必须限制在约 `0～1.2 V`。严禁把 3.3 V 或 5 V 直接接入 ADC。

## 2. Basic 页面

### 2.1 Component Name

生成的 ADC IP 模块名称。

建议使用容易理解的名称：

```text
adc_core
```

后续可在 Verilog 中这样例化：

```verilog
adc_core u_adc (
    // 端口连接
);
```

名称只影响代码可读性，不影响 ADC 性能。

### 2.2 Interface Selection

决定 FPGA 逻辑如何控制 ADC。

| 选项 | 含义 | 适用情况 |
|---|---|---|
| APB | 通过 APB 寄存器配置、启动和读取 ADC | ARM、软核或总线系统 |
| Direct | 直接通过 Verilog 信号控制 ADC | 纯 PL、小型入门工程 |
| Start-of-conversion signal | APB 模式下允许外部 `adc_soc` 信号启动转换 | APB 配置、外部信号触发 |

入门工程推荐选择 `Direct`。此时分辨率、通道和启动信号等由 HDL 端口直接控制。

### 2.3 ADC Clock Source Selection

选择 ADC 的时钟来源。

| 选项 | 含义 |
|---|---|
| OSC clock | 使用 ADC 内部固定振荡时钟 |
| PS clock | 使用处理器系统 PS 提供的时钟 |
| PL clock | 使用 FPGA 逻辑送入 `adc_pl_clk` 的时钟 |

Direct 模式推荐选择 `PL clock`。可以使用 `DR1_PHY_OSCDIV` 产生约 2 MHz 的 PL 时钟。

ADC 工作时钟范围约为：

```text
0.7 MHz ～ 14 MHz
```

### 2.4 Sample Mode Selection

这些模式主要用于 APB 配置方式。在 Direct 模式中，由 HDL 通过 `adc_soc` 控制每次转换，因此选项会变灰。

| 模式 | 含义 |
|---|---|
| Single Mode | 只转换指定的一个逻辑通道 |
| Single Pass Mode | 从通道 0 扫描到指定通道，扫描一遍后停止 |
| Continuous Mode | 从通道 0 扫描到指定通道，然后不断重复 |

Direct 模式中，给 `adc_soc` 一个时钟周期的高脉冲，即可启动一次转换。

### 2.5 ADC Clock Input Frequency (KHz)

填写送入 `adc_pl_clk` 的时钟频率，单位为 kHz。

例如：

```text
2000 KHz = 2 MHz
```

该值应与 HDL 中实际产生的时钟尽量一致。若使用片内振荡器分频，实际频率可能存在一定误差。

### 2.6 ADC Conversion Rate (KSPS)

希望 ADC 达到的转换速率，单位为千次采样每秒：

```text
1000 KSPS = 每秒约 100 万次采样
```

Direct 模式下，该选项通常变灰。此时转换速率由 ADC 时钟和分辨率决定。

### 2.7 Resolution Selection

ADC 分辨率设置：

| 分辨率 | 数字输出范围 | 内部 1.2 V 参考下的理论步进 |
|---|---:|---:|
| 6 bit | 0～63 | 约 19.05 mV |
| 8 bit | 0～255 | 约 4.71 mV |
| 10 bit | 0～1023 | 约 1.17 mV |
| 12 bit | 0～4095 | 约 0.293 mV |

入门工程推荐选择 `12 bit`。

内部参考为 1.2 V、12 位单端采样时，近似换算公式为：

```text
Vin ≈ adc_data × 1.2 / 4095
```

典型数值：

| adc_data | 近似输入电压 |
|---:|---:|
| 0 | 0 V |
| 1024 | 0.3 V |
| 2048 | 0.6 V |
| 3071 | 0.9 V |
| 4095 | 1.2 V |

### 2.8 ADC Clock Frequency

IP 根据配置计算出的 ADC 实际工作时钟。这是只读显示项，不能直接修改。

Direct + PL clock 模式下，它通常等于输入的 PL 时钟频率。

### 2.9 Actual Conversion Rate

根据 ADC 时钟和分辨率计算出的实际转换速率。

12 位转换大约需要 14 个 ADC 时钟周期：

```text
采样率 ≈ ADC时钟频率 / 14
```

示例：

```text
700 KHz / 14 = 50 KSPS
2000 KHz / 14 ≈ 142.9 KSPS
```

### 2.10 Reference Voltage Selection

选择 ADC 的满量程参考电压。

| 选项 | 含义 |
|---|---|
| Internal | 使用芯片内部约 1.2 V 参考源 |
| External | 使用外部参考电压 |

入门工程推荐选择 `Internal`，硬件连接最简单。此时单端输入范围约为 `0～1.2 V`。

### 2.11 ADC Polarity Selection

| 选项 | 实际含义 |
|---|---|
| Unipolar | 单端输入模式 |
| Bipolar | 差分输入模式 |

入门工程推荐选择 `Unipolar`：

- `VP` 接待测模拟电压；
- `VN` 接系统地；
- 输入范围约为 `0～1.2 V`。

`Bipolar` 并不表示可以直接输入相对于系统地的负电压，而是测量 `VP−VN` 的差分电压。差分输入还需要满足共模电压要求。

### 2.12 Direct Output Interface Selection

决定转换结果如何输出。

| 选项 | 含义 |
|---|---|
| Serial | 从 `adc_sob` 串行逐位输出 |
| Parallel | 从 `adc_pob[11:0]` 一次输出完整采样结果 |

入门工程推荐选择 `Parallel`。当 `adc_eoc` 有效时读取 `adc_pob[11:0]`。

### 2.13 External Selection

#### External Mux

用于连接外部模拟多路选择器。例如只有一个 ADC 输入，但希望采集多个外部传感器时，可以由 `adc_muxaddr` 控制外部模拟开关。

入门工程保持不勾选。

#### External Mux IO Delay Cycle

外部模拟开关切换通道后，等待多少个 ADC 时钟周期再进行采样，用于等待模拟信号稳定。

只有启用 `External Mux` 后才有效。

### 2.14 Interrupt Mask

用于屏蔽相应的 ADC 中断。

| 选项 | 含义 |
|---|---|
| Interrupt error | 屏蔽 ADC 错误中断 |
| Interrupt low | 屏蔽低于下限的中断 |
| Interrupt high | 屏蔽高于上限的中断 |
| Interrupt done | 屏蔽转换完成中断 |

Direct 入门工程不使用中断，保持默认即可。可以直接观察 `adc_eoc` 和 `adc_busy`。

### 2.15 Analog Sim File Options

这些选项只用于仿真，不影响开发板上的真实模拟输入。

#### Sim File Path

指定保存模拟输入数据的 `.txt` 文件，仿真模型会从文件读取 VP/VN 或 VAUX 的模拟电压。

暂时不做 ADC 仿真时，保持 `./` 即可。

#### Frequency (KHz)

仿真文件中相邻模拟数据的变化频率。它不是开发板真实 ADC 的采样率。

## 3. Channel Selection 页面

ADC 最多可配置 8 个逻辑采样通道。每个逻辑通道可以映射到一个物理模拟输入。

### 3.1 Single Mode Selection

在 Single Mode 中，指定使用 Channel0～Channel7 中的哪一个逻辑通道。

Direct 模式通常通过下面的端口动态指定：

```verilog
adc_sel_channel[2:0]
```

### 3.2 Channel0～Channel7 Selection

| 选项 | 含义 |
|---|---|
| None | 不使用该逻辑通道 |
| VP/VN | 芯片专用模拟差分输入 |
| vauxP0/vauxN0 | 与普通 PL IO 复用的模拟通道 0 |
| vauxP1/vauxN1 | 与普通 PL IO 复用的模拟通道 1 |
| …… | …… |
| vauxP15/vauxN15 | 与普通 PL IO 复用的模拟通道 15 |

第一版推荐：

```text
Channel0 = VP/VN
Channel1～Channel7 = None
```

Direct 模式下对应的控制值为：

```verilog
adc_channel_sel_0 = 5'd16;  // 将逻辑通道0映射到VP/VN
adc_sel_channel   = 3'd0;   // 当前选择逻辑通道0
adc_channel_en    = 1'b1;   // 使能通道选择
```

VP/VN 是专用模拟引脚，不需要像普通 PL IO 一样分配 FPGA 管脚。

VAUX0～VAUX15 与普通 IO 复用，管脚约束和使用限制更多，初学阶段建议先不使用。

## 4. Threshold Value 页面

用于设置各逻辑通道的上下阈值。

例如，在 12 位模式下设置：

```text
Lower = 1000
Upper = 3000
```

则：

- 采样结果小于 1000 时，可以产生低阈值中断；
- 采样结果大于 3000 时，可以产生高阈值中断；
- 采样结果位于 1000～3000 时，处于设定范围内。

第一版保持默认即可：

```text
Lower = 0
Upper = 4095
```

## 5. Direct 模式输入端口

| 端口 | 含义 | 第一版推荐值 |
|---|---|---|
| `adc_soc` | 启动一次转换，高电平有效 | HDL 产生一个时钟周期的脉冲 |
| `adc_sel_diff` | 单端/差分模式选择 | `1'b0`，单端 |
| `adc_sel_res[1:0]` | ADC 分辨率 | `2'b11`，12 位 |
| `adc_sel_ref` | 内部/外部参考选择 | `1'b1`，内部参考 |
| `adc_enctr[2:0]` | ADC 内部使能控制 | `3'b000` |
| `adc_sel_channel[2:0]` | 当前逻辑通道 | `3'd0` |
| `adc_enable` | ADC 总使能 | 正常采样时为 `1'b1` |
| `adc_dislvl` | ADC 供电异常控制 | 正常工作接 `1'b0` |
| `adc_channel_sel_0[4:0]` | 逻辑通道 0 的物理输入 | `5'd16`，即 VP/VN |
| `adc_channel_sel_1～7` | 其他逻辑通道的物理输入 | 第一版不使用 |
| `adc_channel_en` | 通道选择使能 | `1'b1` |
| `adc_pl_reset_n` | ADC 复位，低电平有效 | 上电时先为 0，再拉高 |
| `adc_pl_clk` | ADC 工作时钟 | 约 2 MHz |

## 6. ADC 输出端口

| 端口 | 含义 |
|---|---|
| `adc_pob[11:0]` | 12 位并行采样结果 |
| `adc_eoc` | 当前通道的一次转换结束 |
| `adc_busy` | ADC 正在转换时为高电平 |
| `adc_channel[2:0]` | 当前完成转换的逻辑通道编号 |

典型的采样结果保存方式：

```verilog
reg [11:0] adc_data;

always @(posedge adc_pl_clk) begin
    if (adc_eoc)
        adc_data <= adc_pob;
end
```

## 7. TLDR1-MiniEVM 硬件连接

根据创龙 TLDR1-MiniEVM 硬件资料，EXPORT2 的 ADC 专用输入为：

| 接口 | 信号 | 连接方法 |
|---|---|---|
| J2 pin 2 | VP | 接待测模拟电压 |
| J2 pin 1 | VN | 单端模式接系统地，并与信号源共地 |

第一次测试建议：

1. 先将输入电压设置为 0 V；
2. 确认开发板与信号源已经共地；
3. 再缓慢增加到 0.3 V、0.6 V、0.9 V；
4. 全程不要超过 1.2 V；
5. 使用万用表确认实际输入电压。

如果使用信号发生器，应先确认它没有叠加直流偏置或输出负电压。

## 8. 推荐入门配置汇总

```text
Component Name        = adc_core
Interface             = Direct
Clock Source          = PL clock
ADC Clock Input       = 2000 KHz
Resolution            = 12 bit
Reference Voltage     = Internal
Polarity              = Unipolar
Direct Output         = Parallel
External Mux          = Disable
Channel0              = VP/VN
Channel1～Channel7    = None
Threshold Lower       = 0
Threshold Upper       = 4095
```

对应的主要 HDL 控制值：

```verilog
adc_sel_diff       = 1'b0;
adc_sel_res        = 2'b11;
adc_sel_ref        = 1'b1;
adc_enctr          = 3'b000;
adc_sel_channel    = 3'd0;
adc_enable         = 1'b1;
adc_dislvl         = 1'b0;
adc_channel_sel_0  = 5'd16;
adc_channel_en     = 1'b1;
```

## 9. 使用 ChipWatcher 观察采样结果

可以在 Verilog 中标记需要观察的信号：

```verilog
(* mark_debug = "true" *) reg  [11:0] adc_data;
(* mark_debug = "true" *) reg         adc_eoc_debug;
(* mark_debug = "true" *) reg         adc_busy_debug;
```

编译并生成位流后，通过 TD 菜单打开：

```text
Tools → Debug Tools → ChipWatcher
```

重点观察：

- `adc_soc`：是否出现启动脉冲；
- `adc_busy_debug`：转换期间是否拉高；
- `adc_eoc_debug`：每次转换结束是否出现脉冲；
- `adc_data`：采样值是否随输入电压变化。

## 10. 初学者常见错误

1. 把 3.3 V 或 5 V 直接接到 VP，可能损坏 ADC 输入。
2. 信号源没有与开发板共地，造成采样值跳动或完全错误。
3. `adc_pl_clk` 超出 0.7～14 MHz 工作范围。
4. `adc_pl_reset_n` 一直为低，ADC 始终处于复位状态。
5. `adc_enable` 没有拉高。
6. `adc_soc` 一直为低，没有启动转换。
7. `adc_channel_sel_0` 没设为 `5'd16`，因此没有选择专用 VP/VN。
8. 在 `adc_eoc` 到来前读取 `adc_pob`，读到的是旧数据。
9. 误把 Bipolar 理解为可以直接输入负电压。
10. 配置的 ADC Clock Input Frequency 与实际 PL 时钟明显不一致。
