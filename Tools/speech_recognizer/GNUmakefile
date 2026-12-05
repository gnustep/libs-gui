include $(GNUSTEP_MAKEFILES)/common.make
include ../../config.make

VERSION = 0.1

# Background server, launched on demand by the speech API.
SERVICE_NAME = GSSpeechRecognitionServer

GSSpeechRecognitionServer_LANGUAGES = English

GSSpeechRecognitionServer_OBJC_FILES = \
	GSSpeechRecognitionEngine.m \
	GSSpeechRecognitionServer.m \
	main.m

# Add includes and link dirs.... 
GSSpeechRecognitionServer_OBJC_FILES += $(RECOGNIZER_ENGINE_CLASS)
GSSpeechRecognitionServer_INCLUDE_DIRS += $(RECOGNIZER_BASE_CFLAGS) \
	-I../../Headers \
	-I../../Headers/Additions
GSSpeechRecognitionServer_LIB_DIRS += -L../../Source/$(GNUSTEP_OBJ_DIR) \
	-L/usr/local/lib -lgnustep-gui \
	$(RECOGNIZER_BASE_LIBS)

ifeq ($(CROSS_COMPILING),yes)
GNUSTEP_MAKE_SERVICES = :
else
GNUSTEP_MAKE_SERVICES = ../$(GNUSTEP_OBJ_DIR)/make_services
endif

include $(GNUSTEP_MAKEFILES)/service.make
