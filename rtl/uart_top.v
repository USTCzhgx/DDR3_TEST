module uart_top# (
    parameter                           CLK_FREQ = 50000000        ,//系统时钟频率
    parameter                           UART_BPS = 115200           //串口波特率
)(
    input                               clk                        ,//系统时钟
    input                               rst_n                      ,//系统复位，低有效

    input                               uart_rxd                   ,//UART接收端口
    output                              uart_rx_done               ,//UART接收完成信号
    output             [   7:0]         uart_rx_data               ,//UART接收到的数据
    
    input                               uart_tx_en                 ,//UART的发送使能
    input              [   7:0]         uart_tx_data               ,//UART要发送的数据
    output                              uart_txd                   ,//UART发送端口
    output                              uart_tx_busy                //发送忙状态信号
    
    );

    uart_rx #(
    .CLK_FREQ                          (CLK_FREQ                  ),
    .UART_BPS                          (UART_BPS )                ) 
    u_uart_rx (
    .clk                               (clk                       ),
    .rst_n                             (rst_n                     ),
    .uart_rxd                          (uart_rxd                  ),

    .uart_rx_done                      (uart_rx_done              ),
    .uart_rx_data                      (uart_rx_data              ) 
    );
    
    uart_tx #(
    .CLK_FREQ                          (CLK_FREQ                  ),
    .UART_BPS                          (UART_BPS )                ) 
     u_uart_tx (
    .clk                               (clk                       ),
    .rst_n                             (rst_n                     ),
    .uart_tx_en                        (uart_tx_en                ),
    .uart_tx_data                      (uart_tx_data              ),
    
    .uart_txd                          (uart_txd                  ),
    .uart_tx_busy                      (uart_tx_busy              ) 
    );

endmodule