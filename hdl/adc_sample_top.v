/**
 * 文件名称：adc_sample_top.v
 * 功能说明：使用 DR1M90 芯片内部的 12 位 ADC，采集 TLDR1-MiniEVM 的 VP/VN 模拟输入。
 * 硬件连接：EXPORT2 的 J2-2 是 VP，连接 0～1.2V 待测电压；J2-1 是 VN，连接系统地。
 * 显示方式：采样电压高于约 0.6V 时，开发板 PL 用户 LED3 点亮。
 * 调试方式：可以在 ChipWatcher 中观察 adc_soc、adc_data、adc_eoc_debug 和 adc_busy_debug。
 */

module adc_sample_top (                         // 定义整个 ADC 采样工程的顶层模块
    output wire led                             // 顶层输出端口，连接开发板上的 PL 用户 LED3
);                                              // 顶层模块端口定义结束

//============================ 1. 产生 ADC 工作时钟 ============================

wire adc_pl_clk;                                // ADC 的 PL 工作时钟，后面同时用于驱动采样控制逻辑

DR1_PHY_OSCDIV #(                               // 例化 DR1 芯片内部的振荡器分频硬核
    .DIV      (128),                            // 将约 266MHz 的片内振荡时钟除以 128，得到约 2MHz
    .EXT_RSTN ("SIG")                           // 选择使用 rstn 信号作为该硬核的外部复位控制
) u_adc_oscdiv (                                // 该振荡器分频实例的名称是 u_adc_oscdiv
    .rstn     (1'b1),                           // 始终给高电平，表示不复位振荡器分频硬核
    .stdby    (1'b0),                           // 始终给低电平，表示不进入待机，持续输出时钟
    .osc_clk  (adc_pl_clk)                      // 将分频后的时钟输出到 adc_pl_clk 信号
);                                              // 振荡器分频硬核例化结束

//============================ 2. 上电与采样状态寄存器 =========================

reg [7:0] startup_count = 8'd0;                 // 上电等待计数器，初始值为 0，最大计到 255

localparam ADC_START     = 2'd0;                 // 状态 0：向 ADC 发出一个时钟周期的启动脉冲
localparam ADC_WAIT_BUSY = 2'd1;                 // 状态 1：等待 ADC 的 busy 信号真正拉高
localparam ADC_WAIT_EOC  = 2'd2;                 // 状态 2：等待 ADC 转换结束，eoc 重新拉高
localparam ADC_GAP       = 2'd3;                 // 状态 3：插入一个低电平间隔，准备下一次启动沿

(* mark_debug = "true" *) reg [1:0] conversion_state = ADC_START; // ADC 转换控制状态，便于在 ChipWatcher 中观察
reg discard_first_conversion = 1'b1;            // 按 ADC 手册要求，丢弃上电后的第一次虚拟转换结果

(* mark_debug = "true" *) reg adc_soc = 1'b0;  // ADC 启动转换脉冲；添加 mark_debug 后可在 ChipWatcher 中观察
wire adc_eoc;                                    // ADC 转换结束信号，EOC 是 End Of Conversion 的缩写
wire adc_busy;                                   // ADC 忙信号，高电平表示 ADC 当前正在执行转换
wire [11:0] adc_pob;                             // ADC 12 位并行原始输出，POB 可以理解为 Parallel Output Bus

(* mark_debug = "true" *) reg adc_eoc_debug = 1'b0;       // 将 adc_eoc 寄存一拍，方便 ChipWatcher 正确识别时钟域
(* mark_debug = "true" *) reg adc_busy_debug = 1'b0;      // 将 adc_busy 寄存一拍，方便 ChipWatcher 正确识别时钟域
(* mark_debug = "true" *) reg [11:0] adc_data = 12'd0;    // 保存最近一次有效采样值，并交给 ChipWatcher 观察

//============================ 3. ADC Direct 接口控制信号 ======================

wire       adc_sel_diff;                        // 输入模式选择：0 是单端输入，1 是差分输入
wire [1:0] adc_sel_res;                         // ADC 分辨率选择信号：00/01/10/11 对应 6/8/10/12 位
wire       adc_sel_ref;                         // 参考电压选择：1 使用片内约 1.2V 参考，0 使用外部参考
wire [2:0] adc_enctr;                           // ADC 内部使能控制信号，正常工作时按照手册接 000
wire [2:0] adc_sel_channel;                     // 选择当前要转换的逻辑通道，范围是逻辑通道 0～7
wire       adc_enable;                          // ADC 总使能信号，高电平时 ADC 进入工作状态
wire       adc_dislvl;                          // ADC 供电异常控制信号，正常供电和正常工作时接低电平
wire [4:0] adc_channel_sel_0;                   // 设置逻辑通道 0 对应哪个物理模拟输入
wire [4:0] adc_channel_sel_1;                   // 设置逻辑通道 1 对应哪个物理模拟输入
wire [4:0] adc_channel_sel_2;                   // 设置逻辑通道 2 对应哪个物理模拟输入
wire [4:0] adc_channel_sel_3;                   // 设置逻辑通道 3 对应哪个物理模拟输入
wire [4:0] adc_channel_sel_4;                   // 设置逻辑通道 4 对应哪个物理模拟输入
wire [4:0] adc_channel_sel_5;                   // 设置逻辑通道 5 对应哪个物理模拟输入
wire [4:0] adc_channel_sel_6;                   // 设置逻辑通道 6 对应哪个物理模拟输入
wire [4:0] adc_channel_sel_7;                   // 设置逻辑通道 7 对应哪个物理模拟输入
wire       adc_channel_en;                      // ADC 通道选择功能使能信号
wire       adc_pl_reset_n;                      // ADC PL 侧复位信号，名称中的 n 表示低电平有效
wire [2:0] adc_channel;                         // ADC 输出的当前逻辑通道编号，本工程暂时不使用它做控制

//============================ 4. 固定 ADC 配置 ================================

assign adc_sel_diff      = 1'b0;                // 选择单端模式：VP 是信号输入，VN 接系统地
assign adc_sel_res       = 2'b11;               // 选择 12 位分辨率，数字结果范围是 0～4095
assign adc_sel_ref       = 1'b1;                // 选择芯片内部约 1.2V 的参考电压
assign adc_enctr         = 3'b000;              // 按 ADC 手册要求，正常工作时 adc_enctr 保持为 000
assign adc_sel_channel   = 3'd0;                // 当前只采集逻辑通道 0
assign adc_dislvl        = 1'b0;                // 表示 ADC 处于正常供电状态
assign adc_channel_sel_0 = 5'd16;               // 数值 16 表示把逻辑通道 0 映射到专用 VP/VN 模拟输入
assign adc_channel_sel_1 = 5'd0;                // 逻辑通道 1 暂不使用，这里的值不会被当前采样流程选中
assign adc_channel_sel_2 = 5'd0;                // 逻辑通道 2 暂不使用
assign adc_channel_sel_3 = 5'd0;                // 逻辑通道 3 暂不使用
assign adc_channel_sel_4 = 5'd0;                // 逻辑通道 4 暂不使用
assign adc_channel_sel_5 = 5'd0;                // 逻辑通道 5 暂不使用
assign adc_channel_sel_6 = 5'd0;                // 逻辑通道 6 暂不使用
assign adc_channel_sel_7 = 5'd0;                // 逻辑通道 7 暂不使用
assign adc_channel_en    = 1'b1;                // 使能逻辑通道到物理模拟输入的映射功能

//============================ 5. ADC 上电启动顺序 =============================

assign adc_enable = (startup_count >= 8'd8);    // 计数到 8 后使能 ADC，之前保持关闭状态
assign adc_pl_reset_n = (startup_count >= 8'd32); // 计数到 32 后释放 ADC 复位，低于 32 时保持复位

// 约 2MHz 时钟下：8 个周期约 4us，32 个周期约 16us，48 个周期约 24us。
// 这样可以先关闭 ADC，再使能 ADC，等待内部参考电压稳定，最后才开始第一次转换。

//============================ 6. 产生采样脉冲并保存结果 ========================

always @(posedge adc_pl_clk) begin              // adc_pl_clk 每出现一个上升沿，就执行一次下面的时序逻辑
    adc_soc <= 1'b0;                             // 默认拉低启动信号，只有 ADC_START 状态会把它拉高一拍
    adc_eoc_debug <= adc_eoc;                    // 每个时钟采样一次 adc_eoc，保存到便于调试的寄存器
    adc_busy_debug <= adc_busy;                  // 每个时钟采样一次 adc_busy，保存到便于调试的寄存器

    if (startup_count != 8'hff) begin            // 如果上电计数器还没有到达最大值 255
        startup_count <= startup_count + 1'b1;   // 计数器加 1，用它产生 ADC 上电等待时间
    end                                          // 上电计数器加一条件结束

    if (startup_count < 8'd48) begin             // 上电后的前 48 个时钟周期只做等待，不允许启动转换
        conversion_state <= ADC_START;           // 等待结束后从“发出启动脉冲”状态开始
        discard_first_conversion <= 1'b1;        // 上电后的第一次转换作为手册要求的虚拟转换丢弃
    end else begin                               // 计数达到 48，说明 ADC 已经使能、复位释放且参考电压已稳定
        case (conversion_state)                  // 根据当前转换状态执行对应的控制操作
            ADC_START: begin                     // 当前需要开始一次新的 ADC 转换
                adc_soc <= 1'b1;                 // 将 adc_soc 拉高一个时钟周期，产生新的上升沿
                conversion_state <= ADC_WAIT_BUSY; // 启动后必须先确认 ADC 已经进入忙状态
            end                                  // ADC_START 状态处理结束

            ADC_WAIT_BUSY: begin                 // 已发出启动命令，等待 ADC 真正开始工作
                if (adc_busy) begin              // busy 拉高说明 ADC 已经接受启动命令并正在转换
                    conversion_state <= ADC_WAIT_EOC; // 接下来等待本次转换完成
                end                              // busy 判断结束
            end                                  // ADC_WAIT_BUSY 状态处理结束

            ADC_WAIT_EOC: begin                  // ADC 正在转换，等待 eoc 重新变成高电平
                if (adc_eoc) begin               // 先见过 busy 后再检测到 eoc，才是真正的转换完成
                    if (discard_first_conversion) begin // 判断本次是否为上电后的虚拟转换
                        discard_first_conversion <= 1'b0; // 虚拟转换只丢弃一次，后续结果都正常保存
                    end else begin               // 当前已经不是第一次虚拟转换
                        adc_data <= adc_pob;      // 把本次有效的 12 位并行采样结果保存到 adc_data
                    end                          // 是否保存本次数据的判断结束
                    conversion_state <= ADC_GAP; // 完成后先保持 soc 低一拍，再启动下一次转换
                end                              // eoc 判断结束
            end                                  // ADC_WAIT_EOC 状态处理结束

            ADC_GAP: begin                       // 在两次转换之间插入一个完整的 soc 低电平周期
                conversion_state <= ADC_START;   // 下一拍重新产生一个新的启动脉冲
            end                                  // ADC_GAP 状态处理结束

            default: begin                       // 如果状态寄存器意外进入未定义值
                conversion_state <= ADC_START;   // 回到安全的启动状态，自动恢复采样流程
                discard_first_conversion <= 1'b1; // 恢复时重新执行一次虚拟转换
            end                                  // 默认恢复分支结束
        endcase                                  // ADC 转换状态选择结束
    end                                          // ADC 上电等待与正常采样分支结束
end                                              // ADC 主时序逻辑结束

//============================ 7. 根据 0.6V 阈值控制 LED ========================

assign led = (adc_data >= 12'd2048);             // 电压大于等于约 0.6V 时 LED 亮，低于约 0.6V 时 LED 灭

// 电压近似换算公式：Vin = adc_data × 1.2V ÷ 4095。
// 0.6V 对应的理论采样值约为 0.6 ÷ 1.2 × 4095 = 2047.5，因此比较值取 2048。
// 如果输入正弦波频率接近 1kHz，LED 每秒会亮灭约 2000 次，肉眼会看到平均亮度而不是明显闪烁。

//============================ 8. 例化 TD 生成的 ADC_CORE IP ===================

ADC_CORE u_ADC_CORE (                            // 例化前面通过 TD IP Catalog 生成的 ADC_CORE 模块
    .adc_soc           (adc_soc),                // 连接启动转换脉冲
    .adc_sel_diff      (adc_sel_diff),           // 连接单端/差分模式选择，本工程固定为单端
    .adc_sel_res       (adc_sel_res),            // 连接分辨率选择，本工程固定为 12 位
    .adc_sel_ref       (adc_sel_ref),            // 连接参考电压选择，本工程固定使用内部 1.2V 参考
    .adc_enctr         (adc_enctr),              // 连接 ADC 内部使能控制，本工程固定为 000
    .adc_sel_channel   (adc_sel_channel),        // 连接当前逻辑通道选择，本工程固定为通道 0
    .adc_enable        (adc_enable),             // 连接 ADC 总使能信号，由上电计数器控制
    .adc_dislvl        (adc_dislvl),             // 连接 ADC 供电状态控制，正常工作固定为 0
    .adc_channel_sel_0 (adc_channel_sel_0),      // 将逻辑通道 0 映射到专用 VP/VN 输入
    .adc_channel_sel_1 (adc_channel_sel_1),      // 连接逻辑通道 1 的物理输入选择，本工程不使用
    .adc_channel_sel_2 (adc_channel_sel_2),      // 连接逻辑通道 2 的物理输入选择，本工程不使用
    .adc_channel_sel_3 (adc_channel_sel_3),      // 连接逻辑通道 3 的物理输入选择，本工程不使用
    .adc_channel_sel_4 (adc_channel_sel_4),      // 连接逻辑通道 4 的物理输入选择，本工程不使用
    .adc_channel_sel_5 (adc_channel_sel_5),      // 连接逻辑通道 5 的物理输入选择，本工程不使用
    .adc_channel_sel_6 (adc_channel_sel_6),      // 连接逻辑通道 6 的物理输入选择，本工程不使用
    .adc_channel_sel_7 (adc_channel_sel_7),      // 连接逻辑通道 7 的物理输入选择，本工程不使用
    .adc_channel_en    (adc_channel_en),         // 连接 ADC 通道映射使能信号
    .adc_pl_reset_n    (adc_pl_reset_n),         // 连接 ADC 低电平有效复位信号
    .adc_pl_clk        (adc_pl_clk),             // 把约 2MHz 时钟送入 ADC IP
    .adc_pob           (adc_pob),                // 接收 ADC 输出的 12 位并行采样结果
    .adc_eoc           (adc_eoc),                // 接收 ADC 转换结束脉冲
    .adc_busy          (adc_busy),               // 接收 ADC 忙状态信号
    .adc_channel       (adc_channel)             // 接收 ADC 当前通道编号，本工程暂时只用于保留连接
);                                              // ADC_CORE IP 例化结束

endmodule                                       // adc_sample_top 顶层模块定义结束
