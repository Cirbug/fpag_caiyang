# TLDR1-MiniEVM 片上 ADC 入门工程

本工程使用 DR1M90 内置的 12 位 ADC，对 EXPORT2 接口的专用 `VP/VN` 模拟输入进行采样。

## 硬件连接

- J2 pin 2：`VP`，接待测模拟电压。
- J2 pin 1：`VN`，单端采样时接系统地，并与信号源地共地。
- 输入范围：`0 V ~ 1.2 V`，严禁直接输入 3.3 V 或 5 V。

建议第一次测试使用可调直流源：先设为 0 V，确认接地后，再缓慢升到 1.0 V。输入低于约 0.6 V 时 PL LED 熄灭，高于约 0.6 V 时点亮。

## TD 工程文件

- 顶层：`hdl/adc_sample_top.v`
- 管脚约束：`constrains/adc_sample.adc`
- 顶层模块：`adc_sample_top`

源码中的 `adc_data`、`adc_soc`、`adc_eoc_debug` 和 `adc_busy_debug` 已添加 `mark_debug`，可用 TD 6.2 的 ChipWatcher 查看采样值和时序。

内部参考电压为 1.2 V，12 位单端采样的近似换算为：

`Vin = adc_data * 1.2 / 4095`
