PACKAGE_NAME = gnustep-gui
include $(GNUSTEP_MAKEFILES)/common.make
include ../../config.make

BUNDLE_NAME = AVCodec
BUNDLE_EXTENSION = .nsmovie

AVCodec_INCLUDE_DIRS += -I../../Headers \
        -I../../Headers/Additions \
        -I../../Source/$(GNUSTEP_TARGET_DIR)

AVCodec_LIB_DIRS += \
	-L../../Source/$(GNUSTEP_OBJ_DIR)

AVCodec_OBJC_FILES = GSMovieView.m GSAudioPlayer.m GSAVUtils.m

AVCodec_PRINCIPAL_CLASS = GSMovieView

AVCodec_OBJCFLAGS += $(MOVIE_BASE_CFLAGS)
AVCodec_BUNDLE_LIBS = $(MOVIE_BASE_LIBS)

include $(GNUSTEP_MAKEFILES)/bundle.make
