/************************************************************\
**	Copyright (c) 2012-2026 Anlogic Inc.
**	All Right Reserved.
\************************************************************/
/************************************************************\
**	Gen time	:	Jul 16 2026 23:13:41
**	IpTool version	:	2026.01(189136 2026/01/26)
**	App version	:	6.2.2(build number:190657)
**	Ip Version	:	1.0
\************************************************************/
`timescale 1ns/1ns
module ADC_CORE
(
  input                         adc_soc,
  input                         adc_sel_diff,
  input   [1:0]                 adc_sel_res,
  input                         adc_sel_ref,
  input   [2:0]                 adc_enctr,
  input   [2:0]                 adc_sel_channel,
  input                         adc_enable,
  input                         adc_dislvl,
  input   [4:0]                 adc_channel_sel_0,
  input   [4:0]                 adc_channel_sel_1,
  input   [4:0]                 adc_channel_sel_2,
  input   [4:0]                 adc_channel_sel_3,
  input   [4:0]                 adc_channel_sel_4,
  input   [4:0]                 adc_channel_sel_5,
  input   [4:0]                 adc_channel_sel_6,
  input   [4:0]                 adc_channel_sel_7,
  input                         adc_channel_en,
  output  [11:0]                adc_pob,
  input                         adc_pl_reset_n,
  input                         adc_pl_clk,
  output                        adc_eoc,
  output                        adc_busy,
  output  [2:0]                 adc_channel
);

  DR1_ADC_ADC_CORE
  #(
      .ANALOG_MUX_EN(0),
      .DIFF_ENABLE(0),
      .RES_SEL(3),
      .REF_SEL(1),
      .ADC_CLK_DIV(0),
      .ADC_CLK_GATE(1),
      .ADC_CLK_SEL(2),
      .REG_ADC_DISLVL(0),
      .REG_ADC_ENABLE(1),
      .EXTERNAL_CHANNEL_SEL(0),
      .CHANNEL_SEL(0),
      .MODE_SEL(3),
      .CHANNEL0_SEL(16),
      .CHANNEL1_SEL(0),
      .ADC_NON_FABRIC_MODE(0),
      .FILE_PATH("./"),
      .CHANGE_CLK(1)
  )DR1_ADC_Inst
  (
      .adc_soc(adc_soc),
      .adc_sel_diff(adc_sel_diff),
      .adc_sel_res(adc_sel_res),
      .adc_sel_ref(adc_sel_ref),
      .adc_enctr(adc_enctr),
      .adc_sel_channel(adc_sel_channel),
      .adc_enable(adc_enable),
      .adc_dislvl(adc_dislvl),
      .adc_channel_sel_0(adc_channel_sel_0),
      .adc_channel_sel_1(adc_channel_sel_1),
      .adc_channel_sel_2(adc_channel_sel_2),
      .adc_channel_sel_3(adc_channel_sel_3),
      .adc_channel_sel_4(adc_channel_sel_4),
      .adc_channel_sel_5(adc_channel_sel_5),
      .adc_channel_sel_6(adc_channel_sel_6),
      .adc_channel_sel_7(adc_channel_sel_7),
      .adc_channel_en(adc_channel_en),
      .adc_pob(adc_pob),
      .adc_pl_reset_n(adc_pl_reset_n),
      .adc_pl_clk(adc_pl_clk),
      .adc_eoc(adc_eoc),
      .adc_busy(adc_busy),
      .adc_channel(adc_channel)
  );
endmodule
