#include <dlfcn.h>
#include <linux/fb.h>
#include <stdarg.h>
#include <stdlib.h>
#include <sys/ioctl.h>
#include <sys/stat.h>

static int is_test_framebuffer(int fd) {
  const char *path = getenv("LOVYANGFX_TEST_FRAMEBUFFER");
  struct stat file, device;
  return path && stat(path, &file) == 0 && fstat(fd, &device) == 0 &&
         file.st_dev == device.st_dev && file.st_ino == device.st_ino;
}

int ioctl(int fd, unsigned long request, ...) {
  va_list args;
  va_start(args, request);
  void *arg = va_arg(args, void *);
  va_end(args);

  // The NIF uses the regular file for mmap and gets the framebuffer layout here.
  if (request == FBIOGET_FSCREENINFO && is_test_framebuffer(fd)) {
    *(struct fb_fix_screeninfo *)arg = (struct fb_fix_screeninfo){
        .line_length = 11, .smem_len = 44};
    return 0;
  }
  if (request == FBIOGET_VSCREENINFO && is_test_framebuffer(fd)) {
    *(struct fb_var_screeninfo *)arg = (struct fb_var_screeninfo){
        .xres = 4, .yres = 3, .xres_virtual = 5, .yres_virtual = 4,
        .xoffset = 1, .yoffset = 1, .bits_per_pixel = 16};
    return 0;
  }

  int (*real_ioctl)(int, unsigned long, ...) = dlsym(RTLD_NEXT, "ioctl");
  return real_ioctl(fd, request, arg);
}
