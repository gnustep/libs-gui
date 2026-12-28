ETOILE_CORE_MODULE = YES

include $(GNUSTEP_MAKEFILES)/common.make
include ../../config.make

# Set the default.  Eventually this should be conditional.
GSSPEECHENGINE = Flite

VERSION = 0.1

# Background server, launched on demand by the speech API.
SERVICE_NAME = GSSpeechServer

GSSpeechServer_LANGUAGES = English

GSSpeechServer_OBJC_FILES = \
	GSSpeechEngine.m \
	GSSpeechServer.m \
	GSSpeechSynthesizer.m \
	main.m

ifeq ($(GSSPEECHENGINE), Flite)
FLITE_BASE_LIBS = -lflite_usenglish -lflite_cmulex -lflite
FLITE_EXTRA_LIBS = -lflite_cmu_us_kal16

GSSpeechServer_OBJC_FILES += FliteSpeechEngine.m
GSSpeechServer_INCLUDE_DIRS += -I/usr/local/include/flite -I../../Headers \
	-I../../Headers/Additions
GSSpeechServer_LIB_DIRS += -L../../Source/$(GNUSTEP_OBJ_DIR) \
	-L/usr/local/lib -lgnustep-gui $(FLITE_EXTRA_LIBS) \
	$(FLITE_BASE_LIBS)
endif

ifeq ($(CROSS_COMPILING),yes)
GNUSTEP_MAKE_SERVICES = :
else
GNUSTEP_MAKE_SERVICES = ../$(GNUSTEP_OBJ_DIR)/make_services
endif

include $(GNUSTEP_MAKEFILES)/service.make
