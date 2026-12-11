# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

# LovyanGFX の Linux framebuffer 描画機能を Erlang NIF としてビルドする。
# elixir_make から呼び出される。Nerves では CC / CXX と ERTS_INCLUDE_DIR
# により対象環境のツールチェーンと NIF ヘッダーが指定される。

# --- 出力先 ---

PRIV_DIR       = $(MIX_APP_PATH)/priv
NIF_SO         = $(PRIV_DIR)/lovyangfx_nif.so
TOOLCHAIN_INFO = $(PRIV_DIR)/.lovyangfx_nif.toolchain

# --- LovyanGFX の取得設定 ---

LGFX_REPO    = https://github.com/lovyan03/LovyanGFX.git
LGFX_VERSION = 1.3.1
LGFX_DIR     = c_src/vendor/lovyangfx
LGFX_SRC     = $(LGFX_DIR)/src

# --- ツールチェーン ---

# ERTS_INCLUDE_DIR が未指定の場合は erl から取得する。
ERTS_INCLUDE_DIR ?= $(shell erl -noshell -eval 'io:format("~ts/erts-~ts/include/", [code:root_dir(), erlang:system_info(version)]), halt().')

CXX          ?= $(CROSSCOMPILE)-g++
TOOLCHAIN_ID  = $(shell $(CXX) -dumpmachine 2>/dev/null || printf '%s' '$(CXX)')

# --- ソースファイル ---

# LovyanGFX の examples_for_PC/CMake_FrameBuffer に準じたソース一覧。
LGFX_SOURCES = \
	$(wildcard $(LGFX_SRC)/lgfx/v1/*.cpp) \
	$(wildcard $(LGFX_SRC)/lgfx/v1/misc/*.cpp) \
	$(wildcard $(LGFX_SRC)/lgfx/v1/platforms/framebuffer/*.cpp) \
	$(wildcard $(LGFX_SRC)/lgfx/Fonts/efont/*.c) \
	$(wildcard $(LGFX_SRC)/lgfx/Fonts/IPA/*.c) \
	$(wildcard $(LGFX_SRC)/lgfx/Fonts/lvgl/*.c) \
	$(wildcard $(LGFX_SRC)/lgfx/utility/*.c) \
	$(wildcard $(LGFX_SRC)/lgfx/v1/lv_font/*.c)

NIF_SOURCES = c_src/lovyangfx_nif.cpp

# --- コンパイル・リンク設定 ---

CPPFLAGS  = -DLGFX_USE_V1 -DLGFX_LINUX_FB \
	-I$(LGFX_SRC) -I$(ERTS_INCLUDE_DIR)
CXXFLAGS += -std=c++17 -O2 -fPIC -fvisibility=hidden -ffunction-sections -fdata-sections -Wno-deprecated-declarations
LDFLAGS   += -shared

# Linux / Nerves 向けの GNU ld オプションは Linux のツールチェーンに限定する。
# Linux 以外のホストでは従来のリンク設定を維持する。
ifneq (,$(findstring linux,$(TOOLCHAIN_ID)))
LDFLAGS   += -Wl,--gc-sections -s
endif
LDLIBS    += -lpthread

# --- ビルドの入口 ---

.PHONY: all clean FORCE check-lgfx-version

ifeq ($(LOVYANGFX_ELIXIR_SKIP_NATIVE),1)
all:
	@mkdir -p $(PRIV_DIR)
	@echo "LOVYANGFX_ELIXIR_SKIP_NATIVE=1 のため LovyanGFX のネイティブビルドを省略します。"
else
all: $(NIF_SO)
endif

# --- LovyanGFX の取得 ---

$(LGFX_DIR):
	@mkdir -p $(dir $(LGFX_DIR))
	@echo "LovyanGFX $(LGFX_VERSION) を取得します。"
	git clone --depth 1 --branch $(LGFX_VERSION) $(LGFX_REPO) $(LGFX_DIR)

# --- ツールチェーンとバージョンの確認 ---

# コンパイラーのターゲットが変わった場合に NIF を再ビルドする。

$(TOOLCHAIN_INFO): FORCE
	@mkdir -p $(PRIV_DIR)
	@current='$(TOOLCHAIN_ID)'; \
	previous="$$(cat "$@" 2>/dev/null || true)"; \
	if [ "$$previous" != "$$current" ]; then \
		printf '%s\n' "$$current" > "$@"; \
	fi

check-lgfx-version: $(LGFX_DIR)
	@grep -qx 'version=$(LGFX_VERSION)' $(LGFX_DIR)/library.properties || \
		{ echo 'LovyanGFX のバージョンが一致しません。tools/update_lovyangfx $(LGFX_VERSION) を実行してください。' >&2; exit 1; }

# --- NIF の生成 ---

$(NIF_SO): $(LGFX_DIR) $(NIF_SOURCES) c_src/icons.cpp Makefile $(TOOLCHAIN_INFO) | check-lgfx-version
	@mkdir -p $(PRIV_DIR)
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $(NIF_SOURCES) $(LGFX_SOURCES) \
		$(LDFLAGS) $(LDLIBS) -o $(NIF_SO)

# --- ビルド成果物の削除 ---

clean:
	$(RM) $(NIF_SO) $(TOOLCHAIN_INFO)
