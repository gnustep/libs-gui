ETOILE_CORE_MODULE = YES

include ../../config.make
include $(GNUSTEP_MAKEFILES)/common.make

VERSION = 0.1

# This is an app not a tool because, eventually, it will present the user
# interface for the GUI part of the speech engine.
APP_NAME = GSSpeechServer
GSSpeechServer_APPLICATION_ICON = SpeechSynthesizer.png

GSSpeechServer_RESOURCE_FILES = SpeechSynthesizer.png

GSSpeechServer_LANGUAGES = English

GSSpeechServer_OBJC_FILES = \
	GSSpeechEngine.m \
	GSSpeechServer.m \
	GSSpeechSynthesizer.m \
	main.m \
	$(SPEECH_ENGINES)

GSSpeechServer_INCLUDE_DIRS += -I/usr/local/include/flite -I../../Headers \
	-I../../Headers/Additions
GSSpeechServer_LIB_DIRS += -L../../Source/$(GNUSTEP_OBJ_DIR) \
	-L/usr/local/lib -lgnustep-gui $(SPEECH_LIBS)

include $(GNUSTEP_MAKEFILES)/application.make
