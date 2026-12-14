# SPDX-License-Identifier: Apache-2.0

if(CONFIG_SOC_NRF54LM20A_CPUAPP)
  board_runner_args(openocd "--cmd-load=nrf54l-load" -c "targets nrf54l.cpu")
  board_runner_args(jlink "--device=nRF54LM20A_M33" "--speed=4000")
endif()

include(${ZEPHYR_BASE}/boards/common/openocd.board.cmake)
include(${ZEPHYR_BASE}/boards/common/nrfutil.board.cmake)
include(${ZEPHYR_BASE}/boards/common/nrfjprog.board.cmake)
include(${ZEPHYR_BASE}/boards/common/jlink.board.cmake)
