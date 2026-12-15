// SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
// SPDX-License-Identifier: Apache-2.0

#include <dlfcn.h>
#include <linux/fb.h>
#include <stdarg.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>

static int is_test_framebuffer(int fd) {
  const char *path = getenv("LOVYANGFX_TEST_FRAMEBUFFER");
  struct stat file, device;
  return path && stat(path, &file) == 0 && fstat(fd, &device) == 0 &&
         file.st_dev == device.st_dev && file.st_ino == device.st_ino;
}

static int is_rgb32(void) {
  const char *layout = getenv("LOVYANGFX_TEST_FRAMEBUFFER_LAYOUT");
  return layout && layout[0] == '3' && layout[1] == '2' && layout[2] == '\0';
}

static int is_rgb565(void) {
  const char *layout = getenv("LOVYANGFX_TEST_FRAMEBUFFER_LAYOUT");
  return layout && strcmp(layout, "16rgb565") == 0;
}

int ioctl(int fd, unsigned long request, ...) {
  va_list args;
  va_start(args, request);
  void *arg = va_arg(args, void *);
  va_end(args);

  // The NIF uses the regular file for mmap and gets the framebuffer layout here.
  if (request == FBIOGET_FSCREENINFO && is_test_framebuffer(fd)) {
    if (is_rgb32()) {
      *(struct fb_fix_screeninfo *)arg = (struct fb_fix_screeninfo){
          .type = FB_TYPE_PACKED_PIXELS, .visual = FB_VISUAL_TRUECOLOR,
          .line_length = 1304, .smem_len = 1304 * 244};
    } else if (is_rgb565()) {
      *(struct fb_fix_screeninfo *)arg = (struct fb_fix_screeninfo){
          .type = FB_TYPE_PACKED_PIXELS, .visual = FB_VISUAL_TRUECOLOR,
          .line_length = 648, .smem_len = 648 * 244};
    } else {
      *(struct fb_fix_screeninfo *)arg = (struct fb_fix_screeninfo){
          .line_length = 11, .smem_len = 44};
    }
    return 0;
  }
  if (request == FBIOGET_VSCREENINFO && is_test_framebuffer(fd)) {
    if (is_rgb32()) {
      *(struct fb_var_screeninfo *)arg = (struct fb_var_screeninfo){
          .xres = 320, .yres = 241, .xres_virtual = 326, .yres_virtual = 244,
          .xoffset = 2, .yoffset = 1, .bits_per_pixel = 32,
          .red = {.offset = 16, .length = 8},
          .green = {.offset = 8, .length = 8},
          .blue = {.offset = 0, .length = 8},
          .transp = {.offset = 24, .length = 8}};
    } else if (is_rgb565()) {
      *(struct fb_var_screeninfo *)arg = (struct fb_var_screeninfo){
          .xres = 320, .yres = 241, .xres_virtual = 324, .yres_virtual = 244,
          .xoffset = 0, .yoffset = 0, .bits_per_pixel = 16,
          .red = {.offset = 11, .length = 5},
          .green = {.offset = 5, .length = 6},
          .blue = {.offset = 0, .length = 5}};
    } else {
      *(struct fb_var_screeninfo *)arg = (struct fb_var_screeninfo){
          .xres = 4, .yres = 3, .xres_virtual = 5, .yres_virtual = 4,
          .xoffset = 1, .yoffset = 1, .bits_per_pixel = 16};
    }
    return 0;
  }

  int (*real_ioctl)(int, unsigned long, ...) = dlsym(RTLD_NEXT, "ioctl");
  return real_ioctl(fd, request, arg);
}
