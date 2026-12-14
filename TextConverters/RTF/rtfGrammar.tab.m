/* A Bison parser, made by GNU Bison 3.8.2.  */

/* Bison implementation for Yacc-like parsers in C

   Copyright (C) 1984, 1989-1990, 2000-2015, 2018-2021 Free Software Foundation,
   Inc.

   This program is free software: you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation, either version 3 of the License, or
   (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program.  If not, see <https://www.gnu.org/licenses/>.  */

/* As a special exception, you may create a larger work that contains
   part or all of the Bison parser skeleton and distribute that work
   under terms of your choice, so long as that work isn't itself a
   parser generator using the skeleton or a modified version thereof
   as a parser skeleton.  Alternatively, if you modify or redistribute
   the parser skeleton itself, you may (at your option) remove this
   special exception, which will cause the skeleton and the resulting
   Bison output files to be licensed under the GNU General Public
   License without this special exception.

   This special exception was added by the Free Software Foundation in
   version 2.2 of Bison.  */

/* C LALR(1) parser skeleton written by Richard Stallman, by
   simplifying the original so-called "semantic" parser.  */

/* DO NOT RELY ON FEATURES THAT ARE NOT DOCUMENTED in the manual,
   especially those whose name start with YY_ or yy_.  They are
   private implementation details that can be changed or removed.  */

/* All symbols defined below should begin with yy or YY, to avoid
   infringing on user name space.  This should be done even for local
   variables, as they might otherwise be expanded by user macros.
   There are some unavoidable exceptions within include files to
   define necessary library symbols; they are noted "INFRINGES ON
   USER NAME SPACE" below.  */

/* Identify Bison output, and Bison version.  */
#define YYBISON 30802

/* Bison version string.  */
#define YYBISON_VERSION "3.8.2"

/* Skeleton name.  */
#define YYSKELETON_NAME "yacc.c"

/* Pure parsers.  */
#define YYPURE 1

/* Push parsers.  */
#define YYPUSH 0

/* Pull parsers.  */
#define YYPULL 1


/* Substitute the variable and function names.  */
#define yyparse         GSRTFparse
#define yylex           GSRTFlex
#define yyerror         GSRTFerror
#define yydebug         GSRTFdebug
#define yynerrs         GSRTFnerrs

/* First part of user prologue.  */
#line 36 "rtfGrammar.y"


/*
  The overall plan is to make this grammer universal in usage.
  Intrested buddies can implement plain C functions to consume what
  the grammer is producing. this way the rtf-grammer-tree can be
  converted to what is needed: GNUstep attributed strings, tex files,
  ...
  
  The plan is laid out by defining a set of C functions which cover
  all what is needed to mangle rtf information (it is NeXT centric
  however and may even lack some features).  Be aware that some
  functions are called at specific times when some information may or
  may not be available. The first argument of all functions is a
  context, which is asked to be maintained by the consumer at
  whichever purpose seems appropriate.  This context must be passed to
  the parser by issuing 'value = GSRTFparse(ctxt, lctxt);' in the
  first place.
*/

#import <AppKit/AppKit.h>
#include <stdlib.h>
#include <string.h>
#include "rtfScanner.h"

/*	this context is passed to the interface functions	*/
typedef void	*GSRTFctxt;
/*#undef YYLSP_NEEDED*/
#define CTXT            ctxt

#define	YYERROR_VERBOSE
#define YYDEBUG 1

#include "RTFConsumerFunctions.h"
/*int GSRTFlex (YYSTYPE *lvalp, RTFscannerCtxt *lctxt); */
int GSRTFlex(void *lvalp, void *lctxt);

/* */
int fieldStart = 0;


#line 118 "rtfGrammar.tab.m"

# ifndef YY_CAST
#  ifdef __cplusplus
#   define YY_CAST(Type, Val) static_cast<Type> (Val)
#   define YY_REINTERPRET_CAST(Type, Val) reinterpret_cast<Type> (Val)
#  else
#   define YY_CAST(Type, Val) ((Type) (Val))
#   define YY_REINTERPRET_CAST(Type, Val) ((Type) (Val))
#  endif
# endif
# ifndef YY_NULLPTR
#  if defined __cplusplus
#   if 201103L <= __cplusplus
#    define YY_NULLPTR nullptr
#   else
#    define YY_NULLPTR 0
#   endif
#  else
#   define YY_NULLPTR ((void*)0)
#  endif
# endif

#include "rtfGrammar.tab.h"
/* Symbol kind.  */
enum yysymbol_kind_t
{
  YYSYMBOL_YYEMPTY = -2,
  YYSYMBOL_YYEOF = 0,                      /* "end of file"  */
  YYSYMBOL_YYerror = 1,                    /* error  */
  YYSYMBOL_YYUNDEF = 2,                    /* "invalid token"  */
  YYSYMBOL_RTFtext = 3,                    /* RTFtext  */
  YYSYMBOL_RTFstart = 4,                   /* RTFstart  */
  YYSYMBOL_RTFansi = 5,                    /* RTFansi  */
  YYSYMBOL_RTFmac = 6,                     /* RTFmac  */
  YYSYMBOL_RTFpc = 7,                      /* RTFpc  */
  YYSYMBOL_RTFpca = 8,                     /* RTFpca  */
  YYSYMBOL_RTFignore = 9,                  /* RTFignore  */
  YYSYMBOL_RTFinfo = 10,                   /* RTFinfo  */
  YYSYMBOL_RTFtitle = 11,                  /* RTFtitle  */
  YYSYMBOL_RTFsubject = 12,                /* RTFsubject  */
  YYSYMBOL_RTFauthor = 13,                 /* RTFauthor  */
  YYSYMBOL_RTFkeywords = 14,               /* RTFkeywords  */
  YYSYMBOL_RTFdoccomm = 15,                /* RTFdoccomm  */
  YYSYMBOL_RTFcompany = 16,                /* RTFcompany  */
  YYSYMBOL_RTFcopyright = 17,              /* RTFcopyright  */
  YYSYMBOL_RTFstylesheet = 18,             /* RTFstylesheet  */
  YYSYMBOL_RTFfootnote = 19,               /* RTFfootnote  */
  YYSYMBOL_RTFheader = 20,                 /* RTFheader  */
  YYSYMBOL_RTFfooter = 21,                 /* RTFfooter  */
  YYSYMBOL_RTFpict = 22,                   /* RTFpict  */
  YYSYMBOL_RTFplain = 23,                  /* RTFplain  */
  YYSYMBOL_RTFparagraph = 24,              /* RTFparagraph  */
  YYSYMBOL_RTFdefaultParagraph = 25,       /* RTFdefaultParagraph  */
  YYSYMBOL_RTFrow = 26,                    /* RTFrow  */
  YYSYMBOL_RTFcell = 27,                   /* RTFcell  */
  YYSYMBOL_RTFtabulator = 28,              /* RTFtabulator  */
  YYSYMBOL_RTFemdash = 29,                 /* RTFemdash  */
  YYSYMBOL_RTFendash = 30,                 /* RTFendash  */
  YYSYMBOL_RTFemspace = 31,                /* RTFemspace  */
  YYSYMBOL_RTFenspace = 32,                /* RTFenspace  */
  YYSYMBOL_RTFbullet = 33,                 /* RTFbullet  */
  YYSYMBOL_RTFfield = 34,                  /* RTFfield  */
  YYSYMBOL_RTFfldinst = 35,                /* RTFfldinst  */
  YYSYMBOL_RTFfldalt = 36,                 /* RTFfldalt  */
  YYSYMBOL_RTFfldrslt = 37,                /* RTFfldrslt  */
  YYSYMBOL_RTFflddirty = 38,               /* RTFflddirty  */
  YYSYMBOL_RTFfldedit = 39,                /* RTFfldedit  */
  YYSYMBOL_RTFfldlock = 40,                /* RTFfldlock  */
  YYSYMBOL_RTFfldpriv = 41,                /* RTFfldpriv  */
  YYSYMBOL_RTFfttruetype = 42,             /* RTFfttruetype  */
  YYSYMBOL_RTFlquote = 43,                 /* RTFlquote  */
  YYSYMBOL_RTFrquote = 44,                 /* RTFrquote  */
  YYSYMBOL_RTFldblquote = 45,              /* RTFldblquote  */
  YYSYMBOL_RTFrdblquote = 46,              /* RTFrdblquote  */
  YYSYMBOL_RTFred = 47,                    /* RTFred  */
  YYSYMBOL_RTFgreen = 48,                  /* RTFgreen  */
  YYSYMBOL_RTFblue = 49,                   /* RTFblue  */
  YYSYMBOL_RTFcolorbg = 50,                /* RTFcolorbg  */
  YYSYMBOL_RTFcolorfg = 51,                /* RTFcolorfg  */
  YYSYMBOL_RTFunderlinecolor = 52,         /* RTFunderlinecolor  */
  YYSYMBOL_RTFcolortable = 53,             /* RTFcolortable  */
  YYSYMBOL_RTFfont = 54,                   /* RTFfont  */
  YYSYMBOL_RTFfontSize = 55,               /* RTFfontSize  */
  YYSYMBOL_RTFNeXTGraphic = 56,            /* RTFNeXTGraphic  */
  YYSYMBOL_RTFNeXTGraphicWidth = 57,       /* RTFNeXTGraphicWidth  */
  YYSYMBOL_RTFNeXTGraphicHeight = 58,      /* RTFNeXTGraphicHeight  */
  YYSYMBOL_RTFNeXTHelpLink = 59,           /* RTFNeXTHelpLink  */
  YYSYMBOL_RTFNeXTHelpMarker = 60,         /* RTFNeXTHelpMarker  */
  YYSYMBOL_RTFNeXTfilename = 61,           /* RTFNeXTfilename  */
  YYSYMBOL_RTFNeXTmarkername = 62,         /* RTFNeXTmarkername  */
  YYSYMBOL_RTFNeXTlinkFilename = 63,       /* RTFNeXTlinkFilename  */
  YYSYMBOL_RTFNeXTlinkMarkername = 64,     /* RTFNeXTlinkMarkername  */
  YYSYMBOL_RTFpaperWidth = 65,             /* RTFpaperWidth  */
  YYSYMBOL_RTFpaperHeight = 66,            /* RTFpaperHeight  */
  YYSYMBOL_RTFmarginLeft = 67,             /* RTFmarginLeft  */
  YYSYMBOL_RTFmarginRight = 68,            /* RTFmarginRight  */
  YYSYMBOL_RTFmarginTop = 69,              /* RTFmarginTop  */
  YYSYMBOL_RTFmarginButtom = 70,           /* RTFmarginButtom  */
  YYSYMBOL_RTFfirstLineIndent = 71,        /* RTFfirstLineIndent  */
  YYSYMBOL_RTFleftIndent = 72,             /* RTFleftIndent  */
  YYSYMBOL_RTFrightIndent = 73,            /* RTFrightIndent  */
  YYSYMBOL_RTFalignCenter = 74,            /* RTFalignCenter  */
  YYSYMBOL_RTFalignJustified = 75,         /* RTFalignJustified  */
  YYSYMBOL_RTFalignLeft = 76,              /* RTFalignLeft  */
  YYSYMBOL_RTFalignRight = 77,             /* RTFalignRight  */
  YYSYMBOL_RTFlineSpace = 78,              /* RTFlineSpace  */
  YYSYMBOL_RTFspaceAbove = 79,             /* RTFspaceAbove  */
  YYSYMBOL_RTFstyle = 80,                  /* RTFstyle  */
  YYSYMBOL_RTFbold = 81,                   /* RTFbold  */
  YYSYMBOL_RTFitalic = 82,                 /* RTFitalic  */
  YYSYMBOL_RTFunderline = 83,              /* RTFunderline  */
  YYSYMBOL_RTFunderlineDot = 84,           /* RTFunderlineDot  */
  YYSYMBOL_RTFunderlineDash = 85,          /* RTFunderlineDash  */
  YYSYMBOL_RTFunderlineDashDot = 86,       /* RTFunderlineDashDot  */
  YYSYMBOL_RTFunderlineDashDotDot = 87,    /* RTFunderlineDashDotDot  */
  YYSYMBOL_RTFunderlineDouble = 88,        /* RTFunderlineDouble  */
  YYSYMBOL_RTFunderlineStop = 89,          /* RTFunderlineStop  */
  YYSYMBOL_RTFunderlineThick = 90,         /* RTFunderlineThick  */
  YYSYMBOL_RTFunderlineThickDot = 91,      /* RTFunderlineThickDot  */
  YYSYMBOL_RTFunderlineThickDash = 92,     /* RTFunderlineThickDash  */
  YYSYMBOL_RTFunderlineThickDashDot = 93,  /* RTFunderlineThickDashDot  */
  YYSYMBOL_RTFunderlineThickDashDotDot = 94, /* RTFunderlineThickDashDotDot  */
  YYSYMBOL_RTFunderlineWord = 95,          /* RTFunderlineWord  */
  YYSYMBOL_RTFstrikethrough = 96,          /* RTFstrikethrough  */
  YYSYMBOL_RTFstrikethroughDouble = 97,    /* RTFstrikethroughDouble  */
  YYSYMBOL_RTFunichar = 98,                /* RTFunichar  */
  YYSYMBOL_RTFsubscript = 99,              /* RTFsubscript  */
  YYSYMBOL_RTFsuperscript = 100,           /* RTFsuperscript  */
  YYSYMBOL_RTFtabstop = 101,               /* RTFtabstop  */
  YYSYMBOL_RTFfcharset = 102,              /* RTFfcharset  */
  YYSYMBOL_RTFfprq = 103,                  /* RTFfprq  */
  YYSYMBOL_RTFcpg = 104,                   /* RTFcpg  */
  YYSYMBOL_RTFansicpg = 105,               /* RTFansicpg  */
  YYSYMBOL_RTFreadOnly = 106,              /* RTFreadOnly  */
  YYSYMBOL_RTFOtherStatement = 107,        /* RTFOtherStatement  */
  YYSYMBOL_RTFfontListStart = 108,         /* RTFfontListStart  */
  YYSYMBOL_RTFfamilyNil = 109,             /* RTFfamilyNil  */
  YYSYMBOL_RTFfamilyRoman = 110,           /* RTFfamilyRoman  */
  YYSYMBOL_RTFfamilySwiss = 111,           /* RTFfamilySwiss  */
  YYSYMBOL_RTFfamilyModern = 112,          /* RTFfamilyModern  */
  YYSYMBOL_RTFfamilyScript = 113,          /* RTFfamilyScript  */
  YYSYMBOL_RTFfamilyDecor = 114,           /* RTFfamilyDecor  */
  YYSYMBOL_RTFfamilyTech = 115,            /* RTFfamilyTech  */
  YYSYMBOL_RTFfamilyBiDi = 116,            /* RTFfamilyBiDi  */
  YYSYMBOL_117_ = 117,                     /* '{'  */
  YYSYMBOL_118_ = 118,                     /* '}'  */
  YYSYMBOL_YYACCEPT = 119,                 /* $accept  */
  YYSYMBOL_rtfFile = 120,                  /* rtfFile  */
  YYSYMBOL_121_1 = 121,                    /* $@1  */
  YYSYMBOL_122_2 = 122,                    /* $@2  */
  YYSYMBOL_rtfCharset = 123,               /* rtfCharset  */
  YYSYMBOL_rtfIngredients = 124,           /* rtfIngredients  */
  YYSYMBOL_rtfBlock = 125,                 /* rtfBlock  */
  YYSYMBOL_126_3 = 126,                    /* $@3  */
  YYSYMBOL_127_4 = 127,                    /* $@4  */
  YYSYMBOL_128_5 = 128,                    /* $@5  */
  YYSYMBOL_129_6 = 129,                    /* $@6  */
  YYSYMBOL_130_7 = 130,                    /* $@7  */
  YYSYMBOL_131_8 = 131,                    /* $@8  */
  YYSYMBOL_132_9 = 132,                    /* $@9  */
  YYSYMBOL_133_10 = 133,                   /* $@10  */
  YYSYMBOL_134_11 = 134,                   /* $@11  */
  YYSYMBOL_135_12 = 135,                   /* $@12  */
  YYSYMBOL_rtfIgnored = 136,               /* rtfIgnored  */
  YYSYMBOL_rtfInfoEntry = 137,             /* rtfInfoEntry  */
  YYSYMBOL_138_13 = 138,                   /* $@13  */
  YYSYMBOL_rtfInfoKey = 139,               /* rtfInfoKey  */
  YYSYMBOL_rtfField = 140,                 /* rtfField  */
  YYSYMBOL_141_14 = 141,                   /* $@14  */
  YYSYMBOL_rtfFieldMod = 142,              /* rtfFieldMod  */
  YYSYMBOL_rtfIgnore = 143,                /* rtfIgnore  */
  YYSYMBOL_rtfFieldinst = 144,             /* rtfFieldinst  */
  YYSYMBOL_145_15 = 145,                   /* $@15  */
  YYSYMBOL_146_16 = 146,                   /* $@16  */
  YYSYMBOL_rtfFieldalt = 147,              /* rtfFieldalt  */
  YYSYMBOL_rtfFieldrslt = 148,             /* rtfFieldrslt  */
  YYSYMBOL_rtfStatementList = 149,         /* rtfStatementList  */
  YYSYMBOL_rtfStatement = 150,             /* rtfStatement  */
  YYSYMBOL_rtfNeXTstuff = 151,             /* rtfNeXTstuff  */
  YYSYMBOL_rtfNeXTGraphic = 152,           /* rtfNeXTGraphic  */
  YYSYMBOL_153_17 = 153,                   /* $@17  */
  YYSYMBOL_154_18 = 154,                   /* $@18  */
  YYSYMBOL_rtfNeXTHelpLink = 155,          /* rtfNeXTHelpLink  */
  YYSYMBOL_156_19 = 156,                   /* $@19  */
  YYSYMBOL_157_20 = 157,                   /* $@20  */
  YYSYMBOL_rtfNeXTHelpMarker = 158,        /* rtfNeXTHelpMarker  */
  YYSYMBOL_159_21 = 159,                   /* $@21  */
  YYSYMBOL_160_22 = 160,                   /* $@22  */
  YYSYMBOL_rtfFontList = 161,              /* rtfFontList  */
  YYSYMBOL_rtfFonts = 162,                 /* rtfFonts  */
  YYSYMBOL_rtfFontStatement = 163,         /* rtfFontStatement  */
  YYSYMBOL_rtfFontAttrs = 164,             /* rtfFontAttrs  */
  YYSYMBOL_rtfFontFamily = 165,            /* rtfFontFamily  */
  YYSYMBOL_rtfColorDef = 166,              /* rtfColorDef  */
  YYSYMBOL_rtfColors = 167,                /* rtfColors  */
  YYSYMBOL_rtfColorStatement = 168         /* rtfColorStatement  */
};
typedef enum yysymbol_kind_t yysymbol_kind_t;




#ifdef short
# undef short
#endif

/* On compilers that do not define __PTRDIFF_MAX__ etc., make sure
   <limits.h> and (if available) <stdint.h> are included
   so that the code can choose integer types of a good width.  */

#ifndef __PTRDIFF_MAX__
# include <limits.h> /* INFRINGES ON USER NAME SPACE */
# if defined __STDC_VERSION__ && 199901 <= __STDC_VERSION__
#  include <stdint.h> /* INFRINGES ON USER NAME SPACE */
#  define YY_STDINT_H
# endif
#endif

/* Narrow types that promote to a signed type and that can represent a
   signed or unsigned integer of at least N bits.  In tables they can
   save space and decrease cache pressure.  Promoting to a signed type
   helps avoid bugs in integer arithmetic.  */

#ifdef __INT_LEAST8_MAX__
typedef __INT_LEAST8_TYPE__ yytype_int8;
#elif defined YY_STDINT_H
typedef int_least8_t yytype_int8;
#else
typedef signed char yytype_int8;
#endif

#ifdef __INT_LEAST16_MAX__
typedef __INT_LEAST16_TYPE__ yytype_int16;
#elif defined YY_STDINT_H
typedef int_least16_t yytype_int16;
#else
typedef short yytype_int16;
#endif

/* Work around bug in HP-UX 11.23, which defines these macros
   incorrectly for preprocessor constants.  This workaround can likely
   be removed in 2023, as HPE has promised support for HP-UX 11.23
   (aka HP-UX 11i v2) only through the end of 2022; see Table 2 of
   <https://h20195.www2.hpe.com/V2/getpdf.aspx/4AA4-7673ENW.pdf>.  */
#ifdef __hpux
# undef UINT_LEAST8_MAX
# undef UINT_LEAST16_MAX
# define UINT_LEAST8_MAX 255
# define UINT_LEAST16_MAX 65535
#endif

#if defined __UINT_LEAST8_MAX__ && __UINT_LEAST8_MAX__ <= __INT_MAX__
typedef __UINT_LEAST8_TYPE__ yytype_uint8;
#elif (!defined __UINT_LEAST8_MAX__ && defined YY_STDINT_H \
       && UINT_LEAST8_MAX <= INT_MAX)
typedef uint_least8_t yytype_uint8;
#elif !defined __UINT_LEAST8_MAX__ && UCHAR_MAX <= INT_MAX
typedef unsigned char yytype_uint8;
#else
typedef short yytype_uint8;
#endif

#if defined __UINT_LEAST16_MAX__ && __UINT_LEAST16_MAX__ <= __INT_MAX__
typedef __UINT_LEAST16_TYPE__ yytype_uint16;
#elif (!defined __UINT_LEAST16_MAX__ && defined YY_STDINT_H \
       && UINT_LEAST16_MAX <= INT_MAX)
typedef uint_least16_t yytype_uint16;
#elif !defined __UINT_LEAST16_MAX__ && USHRT_MAX <= INT_MAX
typedef unsigned short yytype_uint16;
#else
typedef int yytype_uint16;
#endif

#ifndef YYPTRDIFF_T
# if defined __PTRDIFF_TYPE__ && defined __PTRDIFF_MAX__
#  define YYPTRDIFF_T __PTRDIFF_TYPE__
#  define YYPTRDIFF_MAXIMUM __PTRDIFF_MAX__
# elif defined PTRDIFF_MAX
#  ifndef ptrdiff_t
#   include <stddef.h> /* INFRINGES ON USER NAME SPACE */
#  endif
#  define YYPTRDIFF_T ptrdiff_t
#  define YYPTRDIFF_MAXIMUM PTRDIFF_MAX
# else
#  define YYPTRDIFF_T long
#  define YYPTRDIFF_MAXIMUM LONG_MAX
# endif
#endif

#ifndef YYSIZE_T
# ifdef __SIZE_TYPE__
#  define YYSIZE_T __SIZE_TYPE__
# elif defined size_t
#  define YYSIZE_T size_t
# elif defined __STDC_VERSION__ && 199901 <= __STDC_VERSION__
#  include <stddef.h> /* INFRINGES ON USER NAME SPACE */
#  define YYSIZE_T size_t
# else
#  define YYSIZE_T unsigned
# endif
#endif

#define YYSIZE_MAXIMUM                                  \
  YY_CAST (YYPTRDIFF_T,                                 \
           (YYPTRDIFF_MAXIMUM < YY_CAST (YYSIZE_T, -1)  \
            ? YYPTRDIFF_MAXIMUM                         \
            : YY_CAST (YYSIZE_T, -1)))

#define YYSIZEOF(X) YY_CAST (YYPTRDIFF_T, sizeof (X))


/* Stored state numbers (used for stacks). */
typedef yytype_uint8 yy_state_t;

/* State numbers in computations.  */
typedef int yy_state_fast_t;

#ifndef YY_
# if defined YYENABLE_NLS && YYENABLE_NLS
#  if ENABLE_NLS
#   include <libintl.h> /* INFRINGES ON USER NAME SPACE */
#   define YY_(Msgid) dgettext ("bison-runtime", Msgid)
#  endif
# endif
# ifndef YY_
#  define YY_(Msgid) Msgid
# endif
#endif


#ifndef YY_ATTRIBUTE_PURE
# if defined __GNUC__ && 2 < __GNUC__ + (96 <= __GNUC_MINOR__)
#  define YY_ATTRIBUTE_PURE __attribute__ ((__pure__))
# else
#  define YY_ATTRIBUTE_PURE
# endif
#endif

#ifndef YY_ATTRIBUTE_UNUSED
# if defined __GNUC__ && 2 < __GNUC__ + (7 <= __GNUC_MINOR__)
#  define YY_ATTRIBUTE_UNUSED __attribute__ ((__unused__))
# else
#  define YY_ATTRIBUTE_UNUSED
# endif
#endif

/* Suppress unused-variable warnings by "using" E.  */
#if ! defined lint || defined __GNUC__
# define YY_USE(E) ((void) (E))
#else
# define YY_USE(E) /* empty */
#endif

/* Suppress an incorrect diagnostic about yylval being uninitialized.  */
#if defined __GNUC__ && ! defined __ICC && 406 <= __GNUC__ * 100 + __GNUC_MINOR__
# if __GNUC__ * 100 + __GNUC_MINOR__ < 407
#  define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN                           \
    _Pragma ("GCC diagnostic push")                                     \
    _Pragma ("GCC diagnostic ignored \"-Wuninitialized\"")
# else
#  define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN                           \
    _Pragma ("GCC diagnostic push")                                     \
    _Pragma ("GCC diagnostic ignored \"-Wuninitialized\"")              \
    _Pragma ("GCC diagnostic ignored \"-Wmaybe-uninitialized\"")
# endif
# define YY_IGNORE_MAYBE_UNINITIALIZED_END      \
    _Pragma ("GCC diagnostic pop")
#else
# define YY_INITIAL_VALUE(Value) Value
#endif
#ifndef YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
# define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
# define YY_IGNORE_MAYBE_UNINITIALIZED_END
#endif
#ifndef YY_INITIAL_VALUE
# define YY_INITIAL_VALUE(Value) /* Nothing. */
#endif

#if defined __cplusplus && defined __GNUC__ && ! defined __ICC && 6 <= __GNUC__
# define YY_IGNORE_USELESS_CAST_BEGIN                          \
    _Pragma ("GCC diagnostic push")                            \
    _Pragma ("GCC diagnostic ignored \"-Wuseless-cast\"")
# define YY_IGNORE_USELESS_CAST_END            \
    _Pragma ("GCC diagnostic pop")
#endif
#ifndef YY_IGNORE_USELESS_CAST_BEGIN
# define YY_IGNORE_USELESS_CAST_BEGIN
# define YY_IGNORE_USELESS_CAST_END
#endif


#define YY_ASSERT(E) ((void) (0 && (E)))

#if !defined yyoverflow

/* The parser invokes alloca or malloc; define the necessary symbols.  */

# ifdef YYSTACK_USE_ALLOCA
#  if YYSTACK_USE_ALLOCA
#   ifdef __GNUC__
#    define YYSTACK_ALLOC __builtin_alloca
#   elif defined __BUILTIN_VA_ARG_INCR
#    include <alloca.h> /* INFRINGES ON USER NAME SPACE */
#   elif defined _AIX
#    define YYSTACK_ALLOC __alloca
#   elif defined _MSC_VER
#    include <malloc.h> /* INFRINGES ON USER NAME SPACE */
#    define alloca _alloca
#   else
#    define YYSTACK_ALLOC alloca
#    if ! defined _ALLOCA_H && ! defined EXIT_SUCCESS
#     include <stdlib.h> /* INFRINGES ON USER NAME SPACE */
      /* Use EXIT_SUCCESS as a witness for stdlib.h.  */
#     ifndef EXIT_SUCCESS
#      define EXIT_SUCCESS 0
#     endif
#    endif
#   endif
#  endif
# endif

# ifdef YYSTACK_ALLOC
   /* Pacify GCC's 'empty if-body' warning.  */
#  define YYSTACK_FREE(Ptr) do { /* empty */; } while (0)
#  ifndef YYSTACK_ALLOC_MAXIMUM
    /* The OS might guarantee only one guard page at the bottom of the stack,
       and a page size can be as small as 4096 bytes.  So we cannot safely
       invoke alloca (N) if N exceeds 4096.  Use a slightly smaller number
       to allow for a few compiler-allocated temporary stack slots.  */
#   define YYSTACK_ALLOC_MAXIMUM 4032 /* reasonable circa 2006 */
#  endif
# else
#  define YYSTACK_ALLOC YYMALLOC
#  define YYSTACK_FREE YYFREE
#  ifndef YYSTACK_ALLOC_MAXIMUM
#   define YYSTACK_ALLOC_MAXIMUM YYSIZE_MAXIMUM
#  endif
#  if (defined __cplusplus && ! defined EXIT_SUCCESS \
       && ! ((defined YYMALLOC || defined malloc) \
             && (defined YYFREE || defined free)))
#   include <stdlib.h> /* INFRINGES ON USER NAME SPACE */
#   ifndef EXIT_SUCCESS
#    define EXIT_SUCCESS 0
#   endif
#  endif
#  ifndef YYMALLOC
#   define YYMALLOC malloc
#   if ! defined malloc && ! defined EXIT_SUCCESS
void *malloc (YYSIZE_T); /* INFRINGES ON USER NAME SPACE */
#   endif
#  endif
#  ifndef YYFREE
#   define YYFREE free
#   if ! defined free && ! defined EXIT_SUCCESS
void free (void *); /* INFRINGES ON USER NAME SPACE */
#   endif
#  endif
# endif
#endif /* !defined yyoverflow */

#if (! defined yyoverflow \
     && (! defined __cplusplus \
         || (defined YYSTYPE_IS_TRIVIAL && YYSTYPE_IS_TRIVIAL)))

/* A type that is properly aligned for any stack member.  */
union yyalloc
{
  yy_state_t yyss_alloc;
  YYSTYPE yyvs_alloc;
};

/* The size of the maximum gap between one aligned stack and the next.  */
# define YYSTACK_GAP_MAXIMUM (YYSIZEOF (union yyalloc) - 1)

/* The size of an array large to enough to hold all stacks, each with
   N elements.  */
# define YYSTACK_BYTES(N) \
     ((N) * (YYSIZEOF (yy_state_t) + YYSIZEOF (YYSTYPE)) \
      + YYSTACK_GAP_MAXIMUM)

# define YYCOPY_NEEDED 1

/* Relocate STACK from its old location to the new one.  The
   local variables YYSIZE and YYSTACKSIZE give the old and new number of
   elements in the stack, and YYPTR gives the new location of the
   stack.  Advance YYPTR to a properly aligned location for the next
   stack.  */
# define YYSTACK_RELOCATE(Stack_alloc, Stack)                           \
    do                                                                  \
      {                                                                 \
        YYPTRDIFF_T yynewbytes;                                         \
        YYCOPY (&yyptr->Stack_alloc, Stack, yysize);                    \
        Stack = &yyptr->Stack_alloc;                                    \
        yynewbytes = yystacksize * YYSIZEOF (*Stack) + YYSTACK_GAP_MAXIMUM; \
        yyptr += yynewbytes / YYSIZEOF (*yyptr);                        \
      }                                                                 \
    while (0)

#endif

#if defined YYCOPY_NEEDED && YYCOPY_NEEDED
/* Copy COUNT objects from SRC to DST.  The source and destination do
   not overlap.  */
# ifndef YYCOPY
#  if defined __GNUC__ && 1 < __GNUC__
#   define YYCOPY(Dst, Src, Count) \
      __builtin_memcpy (Dst, Src, YY_CAST (YYSIZE_T, (Count)) * sizeof (*(Src)))
#  else
#   define YYCOPY(Dst, Src, Count)              \
      do                                        \
        {                                       \
          YYPTRDIFF_T yyi;                      \
          for (yyi = 0; yyi < (Count); yyi++)   \
            (Dst)[yyi] = (Src)[yyi];            \
        }                                       \
      while (0)
#  endif
# endif
#endif /* !YYCOPY_NEEDED */

/* YYFINAL -- State number of the termination state.  */
#define YYFINAL  4
/* YYLAST -- Last index in YYTABLE.  */
#define YYLAST   2043

/* YYNTOKENS -- Number of terminals.  */
#define YYNTOKENS  119
/* YYNNTS -- Number of nonterminals.  */
#define YYNNTS  50
/* YYNRULES -- Number of rules.  */
#define YYNRULES  158
/* YYNSTATES -- Number of states.  */
#define YYNSTATES  235

/* YYMAXUTOK -- Last valid token kind.  */
#define YYMAXUTOK   371


/* YYTRANSLATE(TOKEN-NUM) -- Symbol number corresponding to TOKEN-NUM
   as returned by yylex, with out-of-bounds checking.  */
#define YYTRANSLATE(YYX)                                \
  (0 <= (YYX) && (YYX) <= YYMAXUTOK                     \
   ? YY_CAST (yysymbol_kind_t, yytranslate[YYX])        \
   : YYSYMBOL_YYUNDEF)

/* YYTRANSLATE[TOKEN-NUM] -- Symbol number corresponding to TOKEN-NUM
   as returned by yylex.  */
static const yytype_int8 yytranslate[] =
{
       0,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,   117,     2,   118,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     1,     2,     3,     4,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      15,    16,    17,    18,    19,    20,    21,    22,    23,    24,
      25,    26,    27,    28,    29,    30,    31,    32,    33,    34,
      35,    36,    37,    38,    39,    40,    41,    42,    43,    44,
      45,    46,    47,    48,    49,    50,    51,    52,    53,    54,
      55,    56,    57,    58,    59,    60,    61,    62,    63,    64,
      65,    66,    67,    68,    69,    70,    71,    72,    73,    74,
      75,    76,    77,    78,    79,    80,    81,    82,    83,    84,
      85,    86,    87,    88,    89,    90,    91,    92,    93,    94,
      95,    96,    97,    98,    99,   100,   101,   102,   103,   104,
     105,   106,   107,   108,   109,   110,   111,   112,   113,   114,
     115,   116
};

#if YYDEBUG
/* YYRLINE[YYN] -- Source line where rule number YYN was defined.  */
static const yytype_int16 yyrline[] =
{
       0,   215,   215,   215,   215,   218,   219,   220,   221,   222,
     225,   226,   227,   228,   229,   230,   231,   232,   235,   235,
     236,   236,   237,   237,   238,   238,   239,   239,   240,   240,
     241,   241,   242,   242,   243,   243,   244,   244,   245,   248,
     249,   252,   252,   255,   256,   257,   258,   259,   260,   261,
     264,   264,   265,   268,   269,   270,   271,   272,   275,   276,
     279,   280,   280,   280,   281,   284,   285,   288,   289,   292,
     293,   294,   301,   308,   315,   322,   329,   336,   343,   350,
     357,   364,   371,   378,   385,   386,   387,   388,   389,   396,
     397,   398,   399,   406,   413,   420,   427,   434,   441,   448,
     455,   462,   469,   476,   483,   490,   491,   498,   505,   512,
     519,   526,   533,   539,   540,   541,   542,   543,   544,   545,
     549,   550,   551,   552,   564,   564,   564,   579,   579,   579,
     593,   593,   593,   602,   605,   606,   607,   608,   614,   617,
     620,   624,   625,   626,   627,   628,   629,   634,   635,   636,
     637,   638,   639,   640,   648,   651,   652,   656,   661
};
#endif

/** Accessing symbol of state STATE.  */
#define YY_ACCESSING_SYMBOL(State) YY_CAST (yysymbol_kind_t, yystos[State])

#if YYDEBUG || 0
/* The user-facing name of the symbol whose (internal) number is
   YYSYMBOL.  No bounds checking.  */
static const char *yysymbol_name (yysymbol_kind_t yysymbol) YY_ATTRIBUTE_UNUSED;

/* YYTNAME[SYMBOL-NUM] -- String name of the symbol SYMBOL-NUM.
   First, the terminals, then, starting at YYNTOKENS, nonterminals.  */
static const char *const yytname[] =
{
  "\"end of file\"", "error", "\"invalid token\"", "RTFtext", "RTFstart",
  "RTFansi", "RTFmac", "RTFpc", "RTFpca", "RTFignore", "RTFinfo",
  "RTFtitle", "RTFsubject", "RTFauthor", "RTFkeywords", "RTFdoccomm",
  "RTFcompany", "RTFcopyright", "RTFstylesheet", "RTFfootnote",
  "RTFheader", "RTFfooter", "RTFpict", "RTFplain", "RTFparagraph",
  "RTFdefaultParagraph", "RTFrow", "RTFcell", "RTFtabulator", "RTFemdash",
  "RTFendash", "RTFemspace", "RTFenspace", "RTFbullet", "RTFfield",
  "RTFfldinst", "RTFfldalt", "RTFfldrslt", "RTFflddirty", "RTFfldedit",
  "RTFfldlock", "RTFfldpriv", "RTFfttruetype", "RTFlquote", "RTFrquote",
  "RTFldblquote", "RTFrdblquote", "RTFred", "RTFgreen", "RTFblue",
  "RTFcolorbg", "RTFcolorfg", "RTFunderlinecolor", "RTFcolortable",
  "RTFfont", "RTFfontSize", "RTFNeXTGraphic", "RTFNeXTGraphicWidth",
  "RTFNeXTGraphicHeight", "RTFNeXTHelpLink", "RTFNeXTHelpMarker",
  "RTFNeXTfilename", "RTFNeXTmarkername", "RTFNeXTlinkFilename",
  "RTFNeXTlinkMarkername", "RTFpaperWidth", "RTFpaperHeight",
  "RTFmarginLeft", "RTFmarginRight", "RTFmarginTop", "RTFmarginButtom",
  "RTFfirstLineIndent", "RTFleftIndent", "RTFrightIndent",
  "RTFalignCenter", "RTFalignJustified", "RTFalignLeft", "RTFalignRight",
  "RTFlineSpace", "RTFspaceAbove", "RTFstyle", "RTFbold", "RTFitalic",
  "RTFunderline", "RTFunderlineDot", "RTFunderlineDash",
  "RTFunderlineDashDot", "RTFunderlineDashDotDot", "RTFunderlineDouble",
  "RTFunderlineStop", "RTFunderlineThick", "RTFunderlineThickDot",
  "RTFunderlineThickDash", "RTFunderlineThickDashDot",
  "RTFunderlineThickDashDotDot", "RTFunderlineWord", "RTFstrikethrough",
  "RTFstrikethroughDouble", "RTFunichar", "RTFsubscript", "RTFsuperscript",
  "RTFtabstop", "RTFfcharset", "RTFfprq", "RTFcpg", "RTFansicpg",
  "RTFreadOnly", "RTFOtherStatement", "RTFfontListStart", "RTFfamilyNil",
  "RTFfamilyRoman", "RTFfamilySwiss", "RTFfamilyModern", "RTFfamilyScript",
  "RTFfamilyDecor", "RTFfamilyTech", "RTFfamilyBiDi", "'{'", "'}'",
  "$accept", "rtfFile", "$@1", "$@2", "rtfCharset", "rtfIngredients",
  "rtfBlock", "$@3", "$@4", "$@5", "$@6", "$@7", "$@8", "$@9", "$@10",
  "$@11", "$@12", "rtfIgnored", "rtfInfoEntry", "$@13", "rtfInfoKey",
  "rtfField", "$@14", "rtfFieldMod", "rtfIgnore", "rtfFieldinst", "$@15",
  "$@16", "rtfFieldalt", "rtfFieldrslt", "rtfStatementList",
  "rtfStatement", "rtfNeXTstuff", "rtfNeXTGraphic", "$@17", "$@18",
  "rtfNeXTHelpLink", "$@19", "$@20", "rtfNeXTHelpMarker", "$@21", "$@22",
  "rtfFontList", "rtfFonts", "rtfFontStatement", "rtfFontAttrs",
  "rtfFontFamily", "rtfColorDef", "rtfColors", "rtfColorStatement", YY_NULLPTR
};

static const char *
yysymbol_name (yysymbol_kind_t yysymbol)
{
  return yytname[yysymbol];
}
#endif

#define YYPACT_NINF (-141)

#define yypact_value_is_default(Yyn) \
  ((Yyn) == YYPACT_NINF)

#define YYTABLE_NINF (-132)

#define yytable_value_is_error(Yyn) \
  0

/* YYPACT[STATE-NUM] -- Index in YYTABLE of the portion describing
   STATE-NUM.  */
static const yytype_int16 yypact[] =
{
    -109,  -141,    19,    17,  -141,  -141,   436,  -141,  -141,  -141,
    -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,
    -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,
    -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,
    -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,
    -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,
    -141,   211,   -93,   -79,  -141,  -141,  -141,  -141,   -86,  -141,
    -141,  -141,    24,    27,    45,    16,    21,    18,    25,    23,
      29,  -141,  -141,  -141,     4,   -53,   543,    45,  -141,  -141,
    -141,  -141,  -141,  -141,  -141,  -141,   -70,  -141,  -141,  -141,
    -141,  -141,  -141,     3,  -141,    26,  -141,  -141,   -43,    22,
     -52,  -141,  -141,    93,   -41,  -141,  -141,  -141,   650,   -40,
    -141,   757,  -141,  -141,   864,   971,  1078,  1185,  1292,  -141,
     -39,  -141,    31,  -141,  -141,  -141,  -141,  -141,  -141,  -141,
     -27,  -141,   -26,  -112,    88,    30,    35,  -141,  -141,  -141,
    1399,  -141,  -141,  -141,  -141,  -141,  -141,   -28,    90,  -141,
      33,   -27,   329,  -141,    92,    64,   121,   122,  -141,  -141,
    -141,  -141,    14,     9,  -141,   153,  -141,  -141,  -141,  -141,
    -141,  -141,  -141,    10,    71,    67,    15,    36,  -141,    96,
      13,  -141,  -141,   271,  -141,    37,   129,  -141,  -141,     6,
      78,   103,  -141,  -141,    77,  -141,   106,  -141,  -141,  -141,
    -141,   148,  1506,  -141,    79,  -141,  1613,  1720,    80,  -141,
    -141,  1926,  -141,  -141,  -141,   106,  -141,  -141,  -141,    84,
    1827,  -141,  -141,    85,  -141
};

/* YYDEFACT[STATE-NUM] -- Default reduction number in state STATE-NUM.
   Performed when YYTABLE does not specify something else to do.  Zero
   means the default is an error.  */
static const yytype_uint8 yydefact[] =
{
       0,     2,     0,     0,     1,    10,     0,    17,    15,     5,
       6,     7,     8,   115,   116,    90,   117,    92,    93,    94,
      72,    73,    74,    75,    76,    77,    78,    79,    80,    81,
      82,    84,    85,    86,    87,    89,    88,    91,    97,    98,
      99,   100,   101,   102,   103,   104,   105,   106,   107,   108,
     109,   110,   111,   112,   113,   114,    95,    96,    83,   118,
     119,     0,     0,    11,    16,    14,    12,    13,     0,   155,
     134,    10,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     4,     9,    38,     0,     0,     0,    10,    10,    43,
      44,    45,    46,    47,    48,    49,     0,    41,    10,    10,
      10,    10,    10,     0,   158,     0,   154,   156,     0,     0,
       0,   133,   135,     0,     0,   121,   122,   123,     0,     0,
      40,     0,    25,    10,     0,     0,     0,     0,     0,    52,
       0,    53,     0,   147,   148,   149,   150,   151,   152,   153,
       0,   141,     0,     0,     0,     0,     0,    19,    21,    23,
       0,    27,    29,    31,    33,    35,    37,     0,     0,   141,
       0,     0,     0,   136,     0,     0,     0,     0,    54,    55,
      56,    57,     0,     0,   157,     0,   138,   145,   142,   143,
     144,   146,   141,     0,     0,     0,     0,     0,    59,     0,
       0,    51,   139,     0,   137,     0,     0,   130,    64,     0,
       0,     0,   140,   124,     0,    10,    65,    61,    68,    10,
      10,     0,     0,    66,     0,    69,     0,     0,     0,   132,
      60,     0,    67,   126,   127,    65,    71,    70,    10,     0,
       0,    62,   129,     0,    63
};

/* YYPGOTO[NTERM-NUM].  */
static const yytype_int16 yypgoto[] =
{
    -141,  -141,  -141,  -141,  -141,   -71,  -140,  -141,  -141,  -141,
    -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,   117,  -141,
    -141,  -141,  -141,  -141,    48,  -141,  -141,  -141,   -20,  -141,
    -141,   -15,  -141,  -141,  -141,  -141,  -141,  -141,  -141,  -141,
    -141,  -141,  -141,  -141,    97,  -135,  -122,  -141,  -141,  -141
};

/* YYDEFGOTO[NTERM-NUM].  */
static const yytype_uint8 yydefgoto[] =
{
       0,     2,     3,    62,    63,     6,    64,    71,    72,    73,
      74,    75,    76,    77,    78,    79,    80,   119,    96,   123,
      97,   130,   131,   157,   189,   173,   215,   233,   214,   191,
     221,    65,   114,   115,   210,   223,   116,   228,   232,   117,
     205,   219,    66,    85,   112,   160,   141,    67,    84,   107
};

/* YYTABLE[YYPACT[STATE-NUM]] -- What to do in state STATE-NUM.  If
   positive, shift that token.  If negative, reduce the rule whose
   number is the opposite.  If YYTABLE_NINF, syntax error.  */
static const yytype_int16 yytable[] =
{
      86,   108,   108,   164,   129,   162,   163,   104,     1,   206,
     168,   169,   170,   171,   200,   187,   118,   121,   159,     4,
     181,     5,   188,   188,   175,    81,    82,   124,   125,   126,
     127,   128,    83,    87,    98,   181,   176,    88,   100,   182,
      99,   -50,   -50,   -50,   -50,   102,   101,   193,   122,   -58,
     -58,   105,   150,   181,   109,   109,    89,    90,    91,    92,
      93,    94,    95,   103,   110,   111,   133,   134,   135,   136,
     137,   138,   139,   140,   132,   177,   142,   147,   148,   156,
     158,   226,   133,   134,   135,   136,   137,   138,   139,   172,
     161,   165,   166,   174,    68,   183,   -18,   167,   -18,   -18,
     -18,   -18,   -20,   -22,   -24,   -24,   -24,   -24,   -24,   -24,
     -24,   -26,   -28,   -30,   -32,   -34,   -18,   -18,   -18,   -18,
     -50,   184,   106,   207,   185,   186,   190,   -36,   194,   195,
     196,   199,   204,   197,   212,   178,   179,   180,   216,   217,
     209,   211,   213,   -18,   -18,   -18,    69,   -18,   -18,   144,
     162,   218,   145,   146,   198,   203,   192,   230,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   177,   208,   220,   224,   -18,
     -18,    70,   231,   234,   120,   229,   227,   143,     0,     0,
     -18,   -18,    68,     0,   -18,     0,   -18,   -18,   -18,   -18,
     -20,   -22,   -24,   -24,   -24,   -24,   -24,   -24,   -24,   -26,
     -28,   -30,   -32,   -34,   -18,   -18,   -18,   -18,   201,     0,
       0,     0,     0,     0,     0,   -36,     0,     0,     0,     0,
       0,     0,     0,     0,     0,   178,   179,   180,     0,     0,
       0,   -18,   -18,   -18,    69,   -18,   -18,     0,     0,     0,
     162,     0,     0,     0,   202,     0,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   177,     0,     0,     0,   -18,   -18,    70,
       0,     0,     0,     0,     0,     0,     0,     0,   -18,   -18,
      68,     0,   -18,     0,   -18,   -18,   -18,   -18,   -20,   -22,
     -24,   -24,   -24,   -24,   -24,   -24,   -24,   -26,   -28,   -30,
     -32,   -34,   -18,   -18,   -18,   -18,     0,     0,     0,     0,
       0,     0,     0,   -36,     0,     0,     0,     0,     0,     0,
       0,     0,     0,   178,   179,   180,     0,     0,     0,   -18,
     -18,   -18,     0,   -18,   -18,     0,     0,     0,   162,     0,
       0,     0,     0,     0,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,   -18,
     -18,     0,     0,     0,     0,   -18,   -18,     7,     0,     8,
       0,     9,    10,    11,    12,     0,   -18,   -18,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    13,
      14,    15,    16,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    17,    18,    19,     0,
      20,    21,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    22,    23,    24,    25,    26,    27,    28,    29,    30,
      31,    32,    33,    34,    35,    36,    37,    38,    39,    40,
      41,    42,    43,    44,    45,    46,    47,    48,    49,    50,
      51,    52,    53,    54,    55,    56,    57,    58,     0,     0,
       0,     0,    59,    60,     7,     0,     8,     0,     9,    10,
      11,    12,     0,    61,    -3,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    13,    14,    15,    16,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    17,    18,    19,     0,    20,    21,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    22,    23,
      24,    25,    26,    27,    28,    29,    30,    31,    32,    33,
      34,    35,    36,    37,    38,    39,    40,    41,    42,    43,
      44,    45,    46,    47,    48,    49,    50,    51,    52,    53,
      54,    55,    56,    57,    58,     0,     0,     0,     0,    59,
      60,     7,     0,     8,     0,     9,    10,    11,    12,     0,
     113,  -120,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    13,    14,    15,    16,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      17,    18,    19,     0,    20,    21,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    22,    23,    24,    25,    26,
      27,    28,    29,    30,    31,    32,    33,    34,    35,    36,
      37,    38,    39,    40,    41,    42,    43,    44,    45,    46,
      47,    48,    49,    50,    51,    52,    53,    54,    55,    56,
      57,    58,     0,     0,     0,     0,    59,    60,     7,     0,
       8,     0,     9,    10,    11,    12,     0,    61,   -39,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      13,    14,    15,    16,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    17,    18,    19,
       0,    20,    21,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    22,    23,    24,    25,    26,    27,    28,    29,
      30,    31,    32,    33,    34,    35,    36,    37,    38,    39,
      40,    41,    42,    43,    44,    45,    46,    47,    48,    49,
      50,    51,    52,    53,    54,    55,    56,    57,    58,     0,
       0,     0,     0,    59,    60,     7,     0,     8,     0,     9,
      10,    11,    12,     0,    61,   149,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    13,    14,    15,
      16,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    17,    18,    19,     0,    20,    21,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    22,
      23,    24,    25,    26,    27,    28,    29,    30,    31,    32,
      33,    34,    35,    36,    37,    38,    39,    40,    41,    42,
      43,    44,    45,    46,    47,    48,    49,    50,    51,    52,
      53,    54,    55,    56,    57,    58,     0,     0,     0,     0,
      59,    60,     7,     0,     8,     0,     9,    10,    11,    12,
       0,    61,   151,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    13,    14,    15,    16,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    17,    18,    19,     0,    20,    21,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    22,    23,    24,    25,
      26,    27,    28,    29,    30,    31,    32,    33,    34,    35,
      36,    37,    38,    39,    40,    41,    42,    43,    44,    45,
      46,    47,    48,    49,    50,    51,    52,    53,    54,    55,
      56,    57,    58,     0,     0,     0,     0,    59,    60,     7,
       0,     8,     0,     9,    10,    11,    12,     0,    61,   152,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    13,    14,    15,    16,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    17,    18,
      19,     0,    20,    21,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    22,    23,    24,    25,    26,    27,    28,
      29,    30,    31,    32,    33,    34,    35,    36,    37,    38,
      39,    40,    41,    42,    43,    44,    45,    46,    47,    48,
      49,    50,    51,    52,    53,    54,    55,    56,    57,    58,
       0,     0,     0,     0,    59,    60,     7,     0,     8,     0,
       9,    10,    11,    12,     0,    61,   153,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    13,    14,
      15,    16,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    17,    18,    19,     0,    20,
      21,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      22,    23,    24,    25,    26,    27,    28,    29,    30,    31,
      32,    33,    34,    35,    36,    37,    38,    39,    40,    41,
      42,    43,    44,    45,    46,    47,    48,    49,    50,    51,
      52,    53,    54,    55,    56,    57,    58,     0,     0,     0,
       0,    59,    60,     7,     0,     8,     0,     9,    10,    11,
      12,     0,    61,   154,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    13,    14,    15,    16,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    17,    18,    19,     0,    20,    21,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    22,    23,    24,
      25,    26,    27,    28,    29,    30,    31,    32,    33,    34,
      35,    36,    37,    38,    39,    40,    41,    42,    43,    44,
      45,    46,    47,    48,    49,    50,    51,    52,    53,    54,
      55,    56,    57,    58,     0,     0,     0,     0,    59,    60,
       7,     0,     8,     0,     9,    10,    11,    12,     0,    61,
     155,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    13,    14,    15,    16,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    17,
      18,    19,     0,    20,    21,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    22,    23,    24,    25,    26,    27,
      28,    29,    30,    31,    32,    33,    34,    35,    36,    37,
      38,    39,    40,    41,    42,    43,    44,    45,    46,    47,
      48,    49,    50,    51,    52,    53,    54,    55,    56,    57,
      58,     0,     0,     0,     0,    59,    60,     7,     0,     8,
       0,     9,    10,    11,    12,     0,    61,   -42,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    13,
      14,    15,    16,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    17,    18,    19,     0,
      20,    21,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    22,    23,    24,    25,    26,    27,    28,    29,    30,
      31,    32,    33,    34,    35,    36,    37,    38,    39,    40,
      41,    42,    43,    44,    45,    46,    47,    48,    49,    50,
      51,    52,    53,    54,    55,    56,    57,    58,     0,     0,
       0,     0,    59,    60,     7,     0,     8,     0,     9,    10,
      11,    12,     0,    61,  -131,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    13,    14,    15,    16,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    17,    18,    19,     0,    20,    21,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    22,    23,
      24,    25,    26,    27,    28,    29,    30,    31,    32,    33,
      34,    35,    36,    37,    38,    39,    40,    41,    42,    43,
      44,    45,    46,    47,    48,    49,    50,    51,    52,    53,
      54,    55,    56,    57,    58,     0,     0,     0,     0,    59,
      60,     7,     0,     8,     0,     9,    10,    11,    12,     0,
      61,   222,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    13,    14,    15,    16,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      17,    18,    19,     0,    20,    21,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    22,    23,    24,    25,    26,
      27,    28,    29,    30,    31,    32,    33,    34,    35,    36,
      37,    38,    39,    40,    41,    42,    43,    44,    45,    46,
      47,    48,    49,    50,    51,    52,    53,    54,    55,    56,
      57,    58,     0,     0,     0,     0,    59,    60,     7,     0,
       8,     0,     9,    10,    11,    12,     0,    61,  -125,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      13,    14,    15,    16,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    17,    18,    19,
       0,    20,    21,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    22,    23,    24,    25,    26,    27,    28,    29,
      30,    31,    32,    33,    34,    35,    36,    37,    38,    39,
      40,    41,    42,    43,    44,    45,    46,    47,    48,    49,
      50,    51,    52,    53,    54,    55,    56,    57,    58,   225,
       0,     0,     0,    59,    60,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    61,  -128,     0,     0,     0,    13,
      14,    15,    16,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    17,    18,    19,     0,
      20,    21,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    22,    23,    24,    25,    26,    27,    28,    29,    30,
      31,    32,    33,    34,    35,    36,    37,    38,    39,    40,
      41,    42,    43,    44,    45,    46,    47,    48,    49,    50,
      51,    52,    53,    54,    55,    56,    57,    58,     0,     0,
       0,     0,    59,    60,     0,     0,     0,     0,     0,     0,
       0,     0,     0,   162
};

static const yytype_int16 yycheck[] =
{
      71,    54,    54,   143,     1,   117,   118,     3,   117,     3,
      38,    39,    40,    41,     1,     1,    87,    88,   140,     0,
     160,     4,     9,     9,   159,   118,   105,    98,    99,   100,
     101,   102,   118,     9,    18,   175,     3,    10,    20,   161,
      19,    38,    39,    40,    41,    22,    21,   182,   118,    35,
      37,    47,   123,   193,   107,   107,    11,    12,    13,    14,
      15,    16,    17,    34,   117,   118,   109,   110,   111,   112,
     113,   114,   115,   116,    48,    42,    54,   118,   118,   118,
      49,   221,   109,   110,   111,   112,   113,   114,   115,   117,
     116,     3,    62,     3,     1,     3,     3,    62,     5,     6,
       7,     8,     9,    10,    11,    12,    13,    14,    15,    16,
      17,    18,    19,    20,    21,    22,    23,    24,    25,    26,
     117,    57,   118,   117,     3,     3,   117,    34,   118,    58,
      63,    35,     3,   118,   205,   102,   103,   104,   209,   210,
      37,    64,    36,    50,    51,    52,    53,    54,    55,    56,
     117,     3,    59,    60,   118,   118,     3,   228,    65,    66,
      67,    68,    69,    70,    71,    72,    73,    74,    75,    76,
      77,    78,    79,    80,    81,    82,    83,    84,    85,    86,
      87,    88,    89,    90,    91,    92,    93,    94,    95,    96,
      97,    98,    99,   100,   101,    42,   118,   118,   118,   106,
     107,   108,   118,   118,    87,   225,   221,   110,    -1,    -1,
     117,   118,     1,    -1,     3,    -1,     5,     6,     7,     8,
       9,    10,    11,    12,    13,    14,    15,    16,    17,    18,
      19,    20,    21,    22,    23,    24,    25,    26,   190,    -1,
      -1,    -1,    -1,    -1,    -1,    34,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,   102,   103,   104,    -1,    -1,
      -1,    50,    51,    52,    53,    54,    55,    -1,    -1,    -1,
     117,    -1,    -1,    -1,     3,    -1,    65,    66,    67,    68,
      69,    70,    71,    72,    73,    74,    75,    76,    77,    78,
      79,    80,    81,    82,    83,    84,    85,    86,    87,    88,
      89,    90,    91,    92,    93,    94,    95,    96,    97,    98,
      99,   100,   101,    42,    -1,    -1,    -1,   106,   107,   108,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   117,   118,
       1,    -1,     3,    -1,     5,     6,     7,     8,     9,    10,
      11,    12,    13,    14,    15,    16,    17,    18,    19,    20,
      21,    22,    23,    24,    25,    26,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    34,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,   102,   103,   104,    -1,    -1,    -1,    50,
      51,    52,    -1,    54,    55,    -1,    -1,    -1,   117,    -1,
      -1,    -1,    -1,    -1,    65,    66,    67,    68,    69,    70,
      71,    72,    73,    74,    75,    76,    77,    78,    79,    80,
      81,    82,    83,    84,    85,    86,    87,    88,    89,    90,
      91,    92,    93,    94,    95,    96,    97,    98,    99,   100,
     101,    -1,    -1,    -1,    -1,   106,   107,     1,    -1,     3,
      -1,     5,     6,     7,     8,    -1,   117,   118,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    23,
      24,    25,    26,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    50,    51,    52,    -1,
      54,    55,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    65,    66,    67,    68,    69,    70,    71,    72,    73,
      74,    75,    76,    77,    78,    79,    80,    81,    82,    83,
      84,    85,    86,    87,    88,    89,    90,    91,    92,    93,
      94,    95,    96,    97,    98,    99,   100,   101,    -1,    -1,
      -1,    -1,   106,   107,     1,    -1,     3,    -1,     5,     6,
       7,     8,    -1,   117,   118,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    23,    24,    25,    26,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    50,    51,    52,    -1,    54,    55,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    65,    66,
      67,    68,    69,    70,    71,    72,    73,    74,    75,    76,
      77,    78,    79,    80,    81,    82,    83,    84,    85,    86,
      87,    88,    89,    90,    91,    92,    93,    94,    95,    96,
      97,    98,    99,   100,   101,    -1,    -1,    -1,    -1,   106,
     107,     1,    -1,     3,    -1,     5,     6,     7,     8,    -1,
     117,   118,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    23,    24,    25,    26,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      50,    51,    52,    -1,    54,    55,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    65,    66,    67,    68,    69,
      70,    71,    72,    73,    74,    75,    76,    77,    78,    79,
      80,    81,    82,    83,    84,    85,    86,    87,    88,    89,
      90,    91,    92,    93,    94,    95,    96,    97,    98,    99,
     100,   101,    -1,    -1,    -1,    -1,   106,   107,     1,    -1,
       3,    -1,     5,     6,     7,     8,    -1,   117,   118,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      23,    24,    25,    26,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    50,    51,    52,
      -1,    54,    55,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    65,    66,    67,    68,    69,    70,    71,    72,
      73,    74,    75,    76,    77,    78,    79,    80,    81,    82,
      83,    84,    85,    86,    87,    88,    89,    90,    91,    92,
      93,    94,    95,    96,    97,    98,    99,   100,   101,    -1,
      -1,    -1,    -1,   106,   107,     1,    -1,     3,    -1,     5,
       6,     7,     8,    -1,   117,   118,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    23,    24,    25,
      26,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    50,    51,    52,    -1,    54,    55,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    65,
      66,    67,    68,    69,    70,    71,    72,    73,    74,    75,
      76,    77,    78,    79,    80,    81,    82,    83,    84,    85,
      86,    87,    88,    89,    90,    91,    92,    93,    94,    95,
      96,    97,    98,    99,   100,   101,    -1,    -1,    -1,    -1,
     106,   107,     1,    -1,     3,    -1,     5,     6,     7,     8,
      -1,   117,   118,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    23,    24,    25,    26,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    50,    51,    52,    -1,    54,    55,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    65,    66,    67,    68,
      69,    70,    71,    72,    73,    74,    75,    76,    77,    78,
      79,    80,    81,    82,    83,    84,    85,    86,    87,    88,
      89,    90,    91,    92,    93,    94,    95,    96,    97,    98,
      99,   100,   101,    -1,    -1,    -1,    -1,   106,   107,     1,
      -1,     3,    -1,     5,     6,     7,     8,    -1,   117,   118,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    23,    24,    25,    26,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    50,    51,
      52,    -1,    54,    55,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    65,    66,    67,    68,    69,    70,    71,
      72,    73,    74,    75,    76,    77,    78,    79,    80,    81,
      82,    83,    84,    85,    86,    87,    88,    89,    90,    91,
      92,    93,    94,    95,    96,    97,    98,    99,   100,   101,
      -1,    -1,    -1,    -1,   106,   107,     1,    -1,     3,    -1,
       5,     6,     7,     8,    -1,   117,   118,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    23,    24,
      25,    26,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    50,    51,    52,    -1,    54,
      55,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      65,    66,    67,    68,    69,    70,    71,    72,    73,    74,
      75,    76,    77,    78,    79,    80,    81,    82,    83,    84,
      85,    86,    87,    88,    89,    90,    91,    92,    93,    94,
      95,    96,    97,    98,    99,   100,   101,    -1,    -1,    -1,
      -1,   106,   107,     1,    -1,     3,    -1,     5,     6,     7,
       8,    -1,   117,   118,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    23,    24,    25,    26,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    50,    51,    52,    -1,    54,    55,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    65,    66,    67,
      68,    69,    70,    71,    72,    73,    74,    75,    76,    77,
      78,    79,    80,    81,    82,    83,    84,    85,    86,    87,
      88,    89,    90,    91,    92,    93,    94,    95,    96,    97,
      98,    99,   100,   101,    -1,    -1,    -1,    -1,   106,   107,
       1,    -1,     3,    -1,     5,     6,     7,     8,    -1,   117,
     118,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    23,    24,    25,    26,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    50,
      51,    52,    -1,    54,    55,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    65,    66,    67,    68,    69,    70,
      71,    72,    73,    74,    75,    76,    77,    78,    79,    80,
      81,    82,    83,    84,    85,    86,    87,    88,    89,    90,
      91,    92,    93,    94,    95,    96,    97,    98,    99,   100,
     101,    -1,    -1,    -1,    -1,   106,   107,     1,    -1,     3,
      -1,     5,     6,     7,     8,    -1,   117,   118,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    23,
      24,    25,    26,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    50,    51,    52,    -1,
      54,    55,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    65,    66,    67,    68,    69,    70,    71,    72,    73,
      74,    75,    76,    77,    78,    79,    80,    81,    82,    83,
      84,    85,    86,    87,    88,    89,    90,    91,    92,    93,
      94,    95,    96,    97,    98,    99,   100,   101,    -1,    -1,
      -1,    -1,   106,   107,     1,    -1,     3,    -1,     5,     6,
       7,     8,    -1,   117,   118,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    23,    24,    25,    26,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    50,    51,    52,    -1,    54,    55,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    65,    66,
      67,    68,    69,    70,    71,    72,    73,    74,    75,    76,
      77,    78,    79,    80,    81,    82,    83,    84,    85,    86,
      87,    88,    89,    90,    91,    92,    93,    94,    95,    96,
      97,    98,    99,   100,   101,    -1,    -1,    -1,    -1,   106,
     107,     1,    -1,     3,    -1,     5,     6,     7,     8,    -1,
     117,   118,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    23,    24,    25,    26,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      50,    51,    52,    -1,    54,    55,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    65,    66,    67,    68,    69,
      70,    71,    72,    73,    74,    75,    76,    77,    78,    79,
      80,    81,    82,    83,    84,    85,    86,    87,    88,    89,
      90,    91,    92,    93,    94,    95,    96,    97,    98,    99,
     100,   101,    -1,    -1,    -1,    -1,   106,   107,     1,    -1,
       3,    -1,     5,     6,     7,     8,    -1,   117,   118,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      23,    24,    25,    26,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    50,    51,    52,
      -1,    54,    55,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    65,    66,    67,    68,    69,    70,    71,    72,
      73,    74,    75,    76,    77,    78,    79,    80,    81,    82,
      83,    84,    85,    86,    87,    88,    89,    90,    91,    92,
      93,    94,    95,    96,    97,    98,    99,   100,   101,     3,
      -1,    -1,    -1,   106,   107,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,   117,   118,    -1,    -1,    -1,    23,
      24,    25,    26,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    50,    51,    52,    -1,
      54,    55,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    65,    66,    67,    68,    69,    70,    71,    72,    73,
      74,    75,    76,    77,    78,    79,    80,    81,    82,    83,
      84,    85,    86,    87,    88,    89,    90,    91,    92,    93,
      94,    95,    96,    97,    98,    99,   100,   101,    -1,    -1,
      -1,    -1,   106,   107,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,   117
};

/* YYSTOS[STATE-NUM] -- The symbol kind of the accessing symbol of
   state STATE-NUM.  */
static const yytype_uint8 yystos[] =
{
       0,   117,   120,   121,     0,     4,   124,     1,     3,     5,
       6,     7,     8,    23,    24,    25,    26,    50,    51,    52,
      54,    55,    65,    66,    67,    68,    69,    70,    71,    72,
      73,    74,    75,    76,    77,    78,    79,    80,    81,    82,
      83,    84,    85,    86,    87,    88,    89,    90,    91,    92,
      93,    94,    95,    96,    97,    98,    99,   100,   101,   106,
     107,   117,   122,   123,   125,   150,   161,   166,     1,    53,
     108,   126,   127,   128,   129,   130,   131,   132,   133,   134,
     135,   118,   105,   118,   167,   162,   124,     9,    10,    11,
      12,    13,    14,    15,    16,    17,   137,   139,    18,    19,
      20,    21,    22,    34,     3,    47,   118,   168,    54,   107,
     117,   118,   163,   117,   151,   152,   155,   158,   124,   136,
     137,   124,   118,   138,   124,   124,   124,   124,   124,     1,
     140,   141,    48,   109,   110,   111,   112,   113,   114,   115,
     116,   165,    54,   163,    56,    59,    60,   118,   118,   118,
     124,   118,   118,   118,   118,   118,   118,   142,    49,   165,
     164,   116,   117,   118,   125,     3,    62,    62,    38,    39,
      40,    41,   117,   144,     3,   164,     3,    42,   102,   103,
     104,   125,   165,     3,    57,     3,     3,     1,     9,   143,
     117,   148,     3,   164,   118,    58,    63,   118,   118,    35,
       1,   143,     3,   118,     3,   159,     3,   117,   118,    37,
     153,    64,   124,    36,   147,   145,   124,   124,     3,   160,
     118,   149,   118,   154,   118,     3,   125,   150,   156,   147,
     124,   118,   157,   146,   118
};

/* YYR1[RULE-NUM] -- Symbol kind of the left-hand side of rule RULE-NUM.  */
static const yytype_uint8 yyr1[] =
{
       0,   119,   121,   122,   120,   123,   123,   123,   123,   123,
     124,   124,   124,   124,   124,   124,   124,   124,   126,   125,
     127,   125,   128,   125,   129,   125,   130,   125,   131,   125,
     132,   125,   133,   125,   134,   125,   135,   125,   125,   136,
     136,   138,   137,   139,   139,   139,   139,   139,   139,   139,
     141,   140,   140,   142,   142,   142,   142,   142,   143,   143,
     144,   145,   146,   144,   144,   147,   147,   148,   148,   149,
     149,   149,   150,   150,   150,   150,   150,   150,   150,   150,
     150,   150,   150,   150,   150,   150,   150,   150,   150,   150,
     150,   150,   150,   150,   150,   150,   150,   150,   150,   150,
     150,   150,   150,   150,   150,   150,   150,   150,   150,   150,
     150,   150,   150,   150,   150,   150,   150,   150,   150,   150,
     151,   151,   151,   151,   153,   154,   152,   156,   157,   155,
     159,   160,   158,   161,   162,   162,   162,   162,   163,   163,
     163,   164,   164,   164,   164,   164,   164,   165,   165,   165,
     165,   165,   165,   165,   166,   167,   167,   168,   168
};

/* YYR2[RULE-NUM] -- Number of symbols on the right-hand side of rule RULE-NUM.  */
static const yytype_int8 yyr2[] =
{
       0,     2,     0,     0,     6,     1,     1,     1,     1,     2,
       0,     2,     2,     2,     2,     2,     2,     2,     0,     5,
       0,     5,     0,     5,     0,     4,     0,     5,     0,     5,
       0,     5,     0,     5,     0,     5,     0,     5,     3,     1,
       1,     0,     3,     1,     1,     1,     1,     1,     1,     1,
       0,     4,     1,     0,     2,     2,     2,     2,     0,     1,
       6,     0,     0,    11,     3,     0,     1,     5,     3,     0,
       2,     2,     1,     1,     1,     1,     1,     1,     1,     1,
       1,     1,     1,     1,     1,     1,     1,     1,     1,     1,
       1,     1,     1,     1,     1,     1,     1,     1,     1,     1,
       1,     1,     1,     1,     1,     1,     1,     1,     1,     1,
       1,     1,     1,     1,     1,     1,     1,     1,     1,     1,
       0,     1,     1,     1,     0,     0,     9,     0,     0,    12,
       0,     0,     8,     4,     0,     2,     4,     6,     4,     5,
       6,     0,     2,     2,     2,     2,     2,     1,     1,     1,
       1,     1,     1,     1,     4,     0,     2,     4,     1
};


enum { YYENOMEM = -2 };

#define yyerrok         (yyerrstatus = 0)
#define yyclearin       (yychar = YYEMPTY)

#define YYACCEPT        goto yyacceptlab
#define YYABORT         goto yyabortlab
#define YYERROR         goto yyerrorlab
#define YYNOMEM         goto yyexhaustedlab


#define YYRECOVERING()  (!!yyerrstatus)

#define YYBACKUP(Token, Value)                                    \
  do                                                              \
    if (yychar == YYEMPTY)                                        \
      {                                                           \
        yychar = (Token);                                         \
        yylval = (Value);                                         \
        YYPOPSTACK (yylen);                                       \
        yystate = *yyssp;                                         \
        goto yybackup;                                            \
      }                                                           \
    else                                                          \
      {                                                           \
        yyerror (ctxt, lctxt, YY_("syntax error: cannot back up")); \
        YYERROR;                                                  \
      }                                                           \
  while (0)

/* Backward compatibility with an undocumented macro.
   Use YYerror or YYUNDEF. */
#define YYERRCODE YYUNDEF


/* Enable debugging if requested.  */
#if YYDEBUG

# ifndef YYFPRINTF
#  include <stdio.h> /* INFRINGES ON USER NAME SPACE */
#  define YYFPRINTF fprintf
# endif

# define YYDPRINTF(Args)                        \
do {                                            \
  if (yydebug)                                  \
    YYFPRINTF Args;                             \
} while (0)




# define YY_SYMBOL_PRINT(Title, Kind, Value, Location)                    \
do {                                                                      \
  if (yydebug)                                                            \
    {                                                                     \
      YYFPRINTF (stderr, "%s ", Title);                                   \
      yy_symbol_print (stderr,                                            \
                  Kind, Value, ctxt, lctxt); \
      YYFPRINTF (stderr, "\n");                                           \
    }                                                                     \
} while (0)


/*-----------------------------------.
| Print this symbol's value on YYO.  |
`-----------------------------------*/

static void
yy_symbol_value_print (FILE *yyo,
                       yysymbol_kind_t yykind, YYSTYPE const * const yyvaluep, void *ctxt, void *lctxt)
{
  FILE *yyoutput = yyo;
  YY_USE (yyoutput);
  YY_USE (ctxt);
  YY_USE (lctxt);
  if (!yyvaluep)
    return;
  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  YY_USE (yykind);
  YY_IGNORE_MAYBE_UNINITIALIZED_END
}


/*---------------------------.
| Print this symbol on YYO.  |
`---------------------------*/

static void
yy_symbol_print (FILE *yyo,
                 yysymbol_kind_t yykind, YYSTYPE const * const yyvaluep, void *ctxt, void *lctxt)
{
  YYFPRINTF (yyo, "%s %s (",
             yykind < YYNTOKENS ? "token" : "nterm", yysymbol_name (yykind));

  yy_symbol_value_print (yyo, yykind, yyvaluep, ctxt, lctxt);
  YYFPRINTF (yyo, ")");
}

/*------------------------------------------------------------------.
| yy_stack_print -- Print the state stack from its BOTTOM up to its |
| TOP (included).                                                   |
`------------------------------------------------------------------*/

static void
yy_stack_print (yy_state_t *yybottom, yy_state_t *yytop)
{
  YYFPRINTF (stderr, "Stack now");
  for (; yybottom <= yytop; yybottom++)
    {
      int yybot = *yybottom;
      YYFPRINTF (stderr, " %d", yybot);
    }
  YYFPRINTF (stderr, "\n");
}

# define YY_STACK_PRINT(Bottom, Top)                            \
do {                                                            \
  if (yydebug)                                                  \
    yy_stack_print ((Bottom), (Top));                           \
} while (0)


/*------------------------------------------------.
| Report that the YYRULE is going to be reduced.  |
`------------------------------------------------*/

static void
yy_reduce_print (yy_state_t *yyssp, YYSTYPE *yyvsp,
                 int yyrule, void *ctxt, void *lctxt)
{
  int yylno = yyrline[yyrule];
  int yynrhs = yyr2[yyrule];
  int yyi;
  YYFPRINTF (stderr, "Reducing stack by rule %d (line %d):\n",
             yyrule - 1, yylno);
  /* The symbols being reduced.  */
  for (yyi = 0; yyi < yynrhs; yyi++)
    {
      YYFPRINTF (stderr, "   $%d = ", yyi + 1);
      yy_symbol_print (stderr,
                       YY_ACCESSING_SYMBOL (+yyssp[yyi + 1 - yynrhs]),
                       &yyvsp[(yyi + 1) - (yynrhs)], ctxt, lctxt);
      YYFPRINTF (stderr, "\n");
    }
}

# define YY_REDUCE_PRINT(Rule)          \
do {                                    \
  if (yydebug)                          \
    yy_reduce_print (yyssp, yyvsp, Rule, ctxt, lctxt); \
} while (0)

/* Nonzero means print parse trace.  It is left uninitialized so that
   multiple parsers can coexist.  */
int yydebug;
#else /* !YYDEBUG */
# define YYDPRINTF(Args) ((void) 0)
# define YY_SYMBOL_PRINT(Title, Kind, Value, Location)
# define YY_STACK_PRINT(Bottom, Top)
# define YY_REDUCE_PRINT(Rule)
#endif /* !YYDEBUG */


/* YYINITDEPTH -- initial size of the parser's stacks.  */
#ifndef YYINITDEPTH
# define YYINITDEPTH 200
#endif

/* YYMAXDEPTH -- maximum size the stacks can grow to (effective only
   if the built-in stack extension method is used).

   Do not make this value too large; the results are undefined if
   YYSTACK_ALLOC_MAXIMUM < YYSTACK_BYTES (YYMAXDEPTH)
   evaluated with infinite-precision integer arithmetic.  */

#ifndef YYMAXDEPTH
# define YYMAXDEPTH 10000
#endif






/*-----------------------------------------------.
| Release the memory associated to this symbol.  |
`-----------------------------------------------*/

static void
yydestruct (const char *yymsg,
            yysymbol_kind_t yykind, YYSTYPE *yyvaluep, void *ctxt, void *lctxt)
{
  YY_USE (yyvaluep);
  YY_USE (ctxt);
  YY_USE (lctxt);
  if (!yymsg)
    yymsg = "Deleting";
  YY_SYMBOL_PRINT (yymsg, yykind, yyvaluep, yylocationp);

  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  YY_USE (yykind);
  YY_IGNORE_MAYBE_UNINITIALIZED_END
}






/*----------.
| yyparse.  |
`----------*/

int
yyparse (void *ctxt, void *lctxt)
{
/* Lookahead token kind.  */
int yychar;


/* The semantic value of the lookahead symbol.  */
/* Default value used for initialization, for pacifying older GCCs
   or non-GCC compilers.  */
YY_INITIAL_VALUE (static YYSTYPE yyval_default;)
YYSTYPE yylval YY_INITIAL_VALUE (= yyval_default);

    /* Number of syntax errors so far.  */
    int yynerrs = 0;

    yy_state_fast_t yystate = 0;
    /* Number of tokens to shift before error messages enabled.  */
    int yyerrstatus = 0;

    /* Refer to the stacks through separate pointers, to allow yyoverflow
       to reallocate them elsewhere.  */

    /* Their size.  */
    YYPTRDIFF_T yystacksize = YYINITDEPTH;

    /* The state stack: array, bottom, top.  */
    yy_state_t yyssa[YYINITDEPTH];
    yy_state_t *yyss = yyssa;
    yy_state_t *yyssp = yyss;

    /* The semantic value stack: array, bottom, top.  */
    YYSTYPE yyvsa[YYINITDEPTH];
    YYSTYPE *yyvs = yyvsa;
    YYSTYPE *yyvsp = yyvs;

  int yyn;
  /* The return value of yyparse.  */
  int yyresult;
  /* Lookahead symbol kind.  */
  yysymbol_kind_t yytoken = YYSYMBOL_YYEMPTY;
  /* The variables used to return semantic value and location from the
     action routines.  */
  YYSTYPE yyval;



#define YYPOPSTACK(N)   (yyvsp -= (N), yyssp -= (N))

  /* The number of symbols on the RHS of the reduced rule.
     Keep to zero when no symbol should be popped.  */
  int yylen = 0;

  YYDPRINTF ((stderr, "Starting parse\n"));

  yychar = YYEMPTY; /* Cause a token to be read.  */

  goto yysetstate;


/*------------------------------------------------------------.
| yynewstate -- push a new state, which is found in yystate.  |
`------------------------------------------------------------*/
yynewstate:
  /* In all cases, when you get here, the value and location stacks
     have just been pushed.  So pushing a state here evens the stacks.  */
  yyssp++;


/*--------------------------------------------------------------------.
| yysetstate -- set current state (the top of the stack) to yystate.  |
`--------------------------------------------------------------------*/
yysetstate:
  YYDPRINTF ((stderr, "Entering state %d\n", yystate));
  YY_ASSERT (0 <= yystate && yystate < YYNSTATES);
  YY_IGNORE_USELESS_CAST_BEGIN
  *yyssp = YY_CAST (yy_state_t, yystate);
  YY_IGNORE_USELESS_CAST_END
  YY_STACK_PRINT (yyss, yyssp);

  if (yyss + yystacksize - 1 <= yyssp)
#if !defined yyoverflow && !defined YYSTACK_RELOCATE
    YYNOMEM;
#else
    {
      /* Get the current used size of the three stacks, in elements.  */
      YYPTRDIFF_T yysize = yyssp - yyss + 1;

# if defined yyoverflow
      {
        /* Give user a chance to reallocate the stack.  Use copies of
           these so that the &'s don't force the real ones into
           memory.  */
        yy_state_t *yyss1 = yyss;
        YYSTYPE *yyvs1 = yyvs;

        /* Each stack pointer address is followed by the size of the
           data in use in that stack, in bytes.  This used to be a
           conditional around just the two extra args, but that might
           be undefined if yyoverflow is a macro.  */
        yyoverflow (YY_("memory exhausted"),
                    &yyss1, yysize * YYSIZEOF (*yyssp),
                    &yyvs1, yysize * YYSIZEOF (*yyvsp),
                    &yystacksize);
        yyss = yyss1;
        yyvs = yyvs1;
      }
# else /* defined YYSTACK_RELOCATE */
      /* Extend the stack our own way.  */
      if (YYMAXDEPTH <= yystacksize)
        YYNOMEM;
      yystacksize *= 2;
      if (YYMAXDEPTH < yystacksize)
        yystacksize = YYMAXDEPTH;

      {
        yy_state_t *yyss1 = yyss;
        union yyalloc *yyptr =
          YY_CAST (union yyalloc *,
                   YYSTACK_ALLOC (YY_CAST (YYSIZE_T, YYSTACK_BYTES (yystacksize))));
        if (! yyptr)
          YYNOMEM;
        YYSTACK_RELOCATE (yyss_alloc, yyss);
        YYSTACK_RELOCATE (yyvs_alloc, yyvs);
#  undef YYSTACK_RELOCATE
        if (yyss1 != yyssa)
          YYSTACK_FREE (yyss1);
      }
# endif

      yyssp = yyss + yysize - 1;
      yyvsp = yyvs + yysize - 1;

      YY_IGNORE_USELESS_CAST_BEGIN
      YYDPRINTF ((stderr, "Stack size increased to %ld\n",
                  YY_CAST (long, yystacksize)));
      YY_IGNORE_USELESS_CAST_END

      if (yyss + yystacksize - 1 <= yyssp)
        YYABORT;
    }
#endif /* !defined yyoverflow && !defined YYSTACK_RELOCATE */


  if (yystate == YYFINAL)
    YYACCEPT;

  goto yybackup;


/*-----------.
| yybackup.  |
`-----------*/
yybackup:
  /* Do appropriate processing given the current state.  Read a
     lookahead token if we need one and don't already have one.  */

  /* First try to decide what to do without reference to lookahead token.  */
  yyn = yypact[yystate];
  if (yypact_value_is_default (yyn))
    goto yydefault;

  /* Not known => get a lookahead token if don't already have one.  */

  /* YYCHAR is either empty, or end-of-input, or a valid lookahead.  */
  if (yychar == YYEMPTY)
    {
      YYDPRINTF ((stderr, "Reading a token\n"));
      yychar = yylex (&yylval, lctxt);
    }

  if (yychar <= YYEOF)
    {
      yychar = YYEOF;
      yytoken = YYSYMBOL_YYEOF;
      YYDPRINTF ((stderr, "Now at end of input.\n"));
    }
  else if (yychar == YYerror)
    {
      /* The scanner already issued an error message, process directly
         to error recovery.  But do not keep the error token as
         lookahead, it is too special and may lead us to an endless
         loop in error recovery. */
      yychar = YYUNDEF;
      yytoken = YYSYMBOL_YYerror;
      goto yyerrlab1;
    }
  else
    {
      yytoken = YYTRANSLATE (yychar);
      YY_SYMBOL_PRINT ("Next token is", yytoken, &yylval, &yylloc);
    }

  /* If the proper action on seeing token YYTOKEN is to reduce or to
     detect an error, take that action.  */
  yyn += yytoken;
  if (yyn < 0 || YYLAST < yyn || yycheck[yyn] != yytoken)
    goto yydefault;
  yyn = yytable[yyn];
  if (yyn <= 0)
    {
      if (yytable_value_is_error (yyn))
        goto yyerrlab;
      yyn = -yyn;
      goto yyreduce;
    }

  /* Count tokens shifted since error; after three, turn off error
     status.  */
  if (yyerrstatus)
    yyerrstatus--;

  /* Shift the lookahead token.  */
  YY_SYMBOL_PRINT ("Shifting", yytoken, &yylval, &yylloc);
  yystate = yyn;
  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  *++yyvsp = yylval;
  YY_IGNORE_MAYBE_UNINITIALIZED_END

  /* Discard the shifted token.  */
  yychar = YYEMPTY;
  goto yynewstate;


/*-----------------------------------------------------------.
| yydefault -- do the default action for the current state.  |
`-----------------------------------------------------------*/
yydefault:
  yyn = yydefact[yystate];
  if (yyn == 0)
    goto yyerrlab;
  goto yyreduce;


/*-----------------------------.
| yyreduce -- do a reduction.  |
`-----------------------------*/
yyreduce:
  /* yyn is the number of a rule to reduce with.  */
  yylen = yyr2[yyn];

  /* If YYLEN is nonzero, implement the default value of the action:
     '$$ = $1'.

     Otherwise, the following line sets YYVAL to garbage.
     This behavior is undocumented and Bison
     users should not rely upon it.  Assigning to YYVAL
     unconditionally makes the parser a bit smaller, and it avoids a
     GCC warning that YYVAL may be used uninitialized.  */
  yyval = yyvsp[1-yylen];


  YY_REDUCE_PRINT (yyn);
  switch (yyn)
    {
  case 2: /* $@1: %empty  */
#line 215 "rtfGrammar.y"
                    { GSRTFstart(CTXT); }
#line 1847 "rtfGrammar.tab.m"
    break;

  case 3: /* $@2: %empty  */
#line 215 "rtfGrammar.y"
                                                                  { GSRTFstop(CTXT); }
#line 1853 "rtfGrammar.tab.m"
    break;

  case 5: /* rtfCharset: RTFansi  */
#line 218 "rtfGrammar.y"
                    { GSRTFencoding(CTXT, 1); }
#line 1859 "rtfGrammar.tab.m"
    break;

  case 6: /* rtfCharset: RTFmac  */
#line 219 "rtfGrammar.y"
                               { GSRTFencoding(CTXT, 2); }
#line 1865 "rtfGrammar.tab.m"
    break;

  case 7: /* rtfCharset: RTFpc  */
#line 220 "rtfGrammar.y"
                               { GSRTFencoding(CTXT, 3); }
#line 1871 "rtfGrammar.tab.m"
    break;

  case 8: /* rtfCharset: RTFpca  */
#line 221 "rtfGrammar.y"
                               { GSRTFencoding(CTXT, 4); }
#line 1877 "rtfGrammar.tab.m"
    break;

  case 9: /* rtfCharset: rtfCharset RTFansicpg  */
#line 222 "rtfGrammar.y"
                                              { GSRTFencoding(CTXT, (yyvsp[0].cmd).parameter); }
#line 1883 "rtfGrammar.tab.m"
    break;

  case 15: /* rtfIngredients: rtfIngredients RTFtext  */
#line 230 "rtfGrammar.y"
                                                        { GSRTFmangleText(CTXT, (yyvsp[0].text)); free((void *)(yyvsp[0].text)); }
#line 1889 "rtfGrammar.tab.m"
    break;

  case 18: /* $@3: %empty  */
#line 235 "rtfGrammar.y"
                    { GSRTFopenBlock(CTXT, NO); }
#line 1895 "rtfGrammar.tab.m"
    break;

  case 19: /* rtfBlock: '{' $@3 rtfIngredients rtfNeXTstuff '}'  */
#line 235 "rtfGrammar.y"
                                                                                  { GSRTFcloseBlock(CTXT, NO); }
#line 1901 "rtfGrammar.tab.m"
    break;

  case 20: /* $@4: %empty  */
#line 236 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, YES); }
#line 1907 "rtfGrammar.tab.m"
    break;

  case 21: /* rtfBlock: '{' $@4 RTFignore rtfIgnored '}'  */
#line 236 "rtfGrammar.y"
                                                                                    { GSRTFcloseBlock(CTXT, YES); }
#line 1913 "rtfGrammar.tab.m"
    break;

  case 22: /* $@5: %empty  */
#line 237 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, YES); }
#line 1919 "rtfGrammar.tab.m"
    break;

  case 23: /* rtfBlock: '{' $@5 RTFinfo rtfIngredients '}'  */
#line 237 "rtfGrammar.y"
                                                                                      { GSRTFcloseBlock(CTXT, YES); }
#line 1925 "rtfGrammar.tab.m"
    break;

  case 24: /* $@6: %empty  */
#line 238 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, YES); }
#line 1931 "rtfGrammar.tab.m"
    break;

  case 25: /* rtfBlock: '{' $@6 rtfInfoEntry '}'  */
#line 238 "rtfGrammar.y"
                                                                            { GSRTFcloseBlock(CTXT, YES); }
#line 1937 "rtfGrammar.tab.m"
    break;

  case 26: /* $@7: %empty  */
#line 239 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, YES); }
#line 1943 "rtfGrammar.tab.m"
    break;

  case 27: /* rtfBlock: '{' $@7 RTFstylesheet rtfIngredients '}'  */
#line 239 "rtfGrammar.y"
                                                                                            { GSRTFcloseBlock(CTXT, YES); }
#line 1949 "rtfGrammar.tab.m"
    break;

  case 28: /* $@8: %empty  */
#line 240 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, YES); }
#line 1955 "rtfGrammar.tab.m"
    break;

  case 29: /* rtfBlock: '{' $@8 RTFfootnote rtfIngredients '}'  */
#line 240 "rtfGrammar.y"
                                                                                          { GSRTFcloseBlock(CTXT, YES); }
#line 1961 "rtfGrammar.tab.m"
    break;

  case 30: /* $@9: %empty  */
#line 241 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, YES); }
#line 1967 "rtfGrammar.tab.m"
    break;

  case 31: /* rtfBlock: '{' $@9 RTFheader rtfIngredients '}'  */
#line 241 "rtfGrammar.y"
                                                                                        { GSRTFcloseBlock(CTXT, YES); }
#line 1973 "rtfGrammar.tab.m"
    break;

  case 32: /* $@10: %empty  */
#line 242 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, YES); }
#line 1979 "rtfGrammar.tab.m"
    break;

  case 33: /* rtfBlock: '{' $@10 RTFfooter rtfIngredients '}'  */
#line 242 "rtfGrammar.y"
                                                                                        { GSRTFcloseBlock(CTXT, YES); }
#line 1985 "rtfGrammar.tab.m"
    break;

  case 34: /* $@11: %empty  */
#line 243 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, YES); }
#line 1991 "rtfGrammar.tab.m"
    break;

  case 35: /* rtfBlock: '{' $@11 RTFpict rtfIngredients '}'  */
#line 243 "rtfGrammar.y"
                                                                                      { GSRTFcloseBlock(CTXT, YES); }
#line 1997 "rtfGrammar.tab.m"
    break;

  case 36: /* $@12: %empty  */
#line 244 "rtfGrammar.y"
                            { GSRTFopenBlock(CTXT, NO); }
#line 2003 "rtfGrammar.tab.m"
    break;

  case 37: /* rtfBlock: '{' $@12 RTFfield rtfField '}'  */
#line 244 "rtfGrammar.y"
                                                                                { GSRTFcloseBlock(CTXT, NO); }
#line 2009 "rtfGrammar.tab.m"
    break;

  case 41: /* $@13: %empty  */
#line 252 "rtfGrammar.y"
                           { GSRTFopenInfo(CTXT); }
#line 2015 "rtfGrammar.tab.m"
    break;

  case 42: /* rtfInfoEntry: rtfInfoKey $@13 rtfIngredients  */
#line 252 "rtfGrammar.y"
                                                                   { GSRTFcloseInfo(CTXT, (yyvsp[-2].number)); }
#line 2021 "rtfGrammar.tab.m"
    break;

  case 43: /* rtfInfoKey: RTFtitle  */
#line 255 "rtfGrammar.y"
                                { (yyval.number) = RTFinfoTitle; }
#line 2027 "rtfGrammar.tab.m"
    break;

  case 44: /* rtfInfoKey: RTFsubject  */
#line 256 "rtfGrammar.y"
                                        { (yyval.number) = RTFinfoSubject; }
#line 2033 "rtfGrammar.tab.m"
    break;

  case 45: /* rtfInfoKey: RTFauthor  */
#line 257 "rtfGrammar.y"
                                        { (yyval.number) = RTFinfoAuthor; }
#line 2039 "rtfGrammar.tab.m"
    break;

  case 46: /* rtfInfoKey: RTFkeywords  */
#line 258 "rtfGrammar.y"
                                        { (yyval.number) = RTFinfoKeywords; }
#line 2045 "rtfGrammar.tab.m"
    break;

  case 47: /* rtfInfoKey: RTFdoccomm  */
#line 259 "rtfGrammar.y"
                                        { (yyval.number) = RTFinfoComment; }
#line 2051 "rtfGrammar.tab.m"
    break;

  case 48: /* rtfInfoKey: RTFcompany  */
#line 260 "rtfGrammar.y"
                                        { (yyval.number) = RTFinfoCompany; }
#line 2057 "rtfGrammar.tab.m"
    break;

  case 49: /* rtfInfoKey: RTFcopyright  */
#line 261 "rtfGrammar.y"
                                        { (yyval.number) = RTFinfoCopyright; }
#line 2063 "rtfGrammar.tab.m"
    break;

  case 50: /* $@14: %empty  */
#line 264 "rtfGrammar.y"
          { fieldStart = GSRTFgetPosition(CTXT);}
#line 2069 "rtfGrammar.tab.m"
    break;

  case 51: /* rtfField: $@14 rtfFieldMod rtfFieldinst rtfFieldrslt  */
#line 264 "rtfGrammar.y"
                                                                                        { GSRTFaddField(CTXT, fieldStart, (yyvsp[-1].text)); free((void *)(yyvsp[-1].text)); }
#line 2075 "rtfGrammar.tab.m"
    break;

  case 60: /* rtfFieldinst: '{' rtfIgnore RTFfldinst RTFtext rtfFieldalt '}'  */
#line 279 "rtfGrammar.y"
                                                               { (yyval.text) = (yyvsp[-2].text);}
#line 2081 "rtfGrammar.tab.m"
    break;

  case 61: /* $@15: %empty  */
#line 280 "rtfGrammar.y"
                                               { GSRTFopenBlock(CTXT, YES); }
#line 2087 "rtfGrammar.tab.m"
    break;

  case 62: /* $@16: %empty  */
#line 280 "rtfGrammar.y"
                                                                                                                       { GSRTFcloseBlock(CTXT, YES); }
#line 2093 "rtfGrammar.tab.m"
    break;

  case 63: /* rtfFieldinst: '{' rtfIgnore RTFfldinst '{' $@15 rtfStatementList RTFtext rtfFieldalt '}' $@16 '}'  */
#line 280 "rtfGrammar.y"
                                                                                                                                                           { (yyval.text) = (yyvsp[-4].text);}
#line 2099 "rtfGrammar.tab.m"
    break;

  case 64: /* rtfFieldinst: '{' error '}'  */
#line 281 "rtfGrammar.y"
                                { (yyval.text) = NULL;}
#line 2105 "rtfGrammar.tab.m"
    break;

  case 72: /* rtfStatement: RTFfont  */
#line 301 "rtfGrammar.y"
                                                { int font;
		    
						  if ((yyvsp[0].cmd).isEmpty)
						      font = 0;
						  else
						      font = (yyvsp[0].cmd).parameter;
						  GSRTFfontNumber(CTXT, font); }
#line 2117 "rtfGrammar.tab.m"
    break;

  case 73: /* rtfStatement: RTFfontSize  */
#line 308 "rtfGrammar.y"
                                                { int size;

						  if ((yyvsp[0].cmd).isEmpty)
						      size = 24;
						  else
						      size = (yyvsp[0].cmd).parameter;
						  GSRTFfontSize(CTXT, size); }
#line 2129 "rtfGrammar.tab.m"
    break;

  case 74: /* rtfStatement: RTFpaperWidth  */
#line 315 "rtfGrammar.y"
                                                { int width; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      width = 12240;
						  else
						      width = (yyvsp[0].cmd).parameter;
						  GSRTFpaperWidth(CTXT, width);}
#line 2141 "rtfGrammar.tab.m"
    break;

  case 75: /* rtfStatement: RTFpaperHeight  */
#line 322 "rtfGrammar.y"
                                                { int height; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      height = 15840;
						  else
						      height = (yyvsp[0].cmd).parameter;
						  GSRTFpaperHeight(CTXT, height);}
#line 2153 "rtfGrammar.tab.m"
    break;

  case 76: /* rtfStatement: RTFmarginLeft  */
#line 329 "rtfGrammar.y"
                                                { int margin; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      margin = 1800;
						  else
						      margin = (yyvsp[0].cmd).parameter;
						  GSRTFmarginLeft(CTXT, margin);}
#line 2165 "rtfGrammar.tab.m"
    break;

  case 77: /* rtfStatement: RTFmarginRight  */
#line 336 "rtfGrammar.y"
                                                { int margin; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      margin = 1800;
						  else
						      margin = (yyvsp[0].cmd).parameter;
						  GSRTFmarginRight(CTXT, margin); }
#line 2177 "rtfGrammar.tab.m"
    break;

  case 78: /* rtfStatement: RTFmarginTop  */
#line 343 "rtfGrammar.y"
                                                { int margin; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      margin = 1440;
						  else
						      margin = (yyvsp[0].cmd).parameter;
						  GSRTFmarginTop(CTXT, margin); }
#line 2189 "rtfGrammar.tab.m"
    break;

  case 79: /* rtfStatement: RTFmarginButtom  */
#line 350 "rtfGrammar.y"
                                                { int margin; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      margin = 1440;
						  else
						      margin = (yyvsp[0].cmd).parameter;
						  GSRTFmarginButtom(CTXT, margin); }
#line 2201 "rtfGrammar.tab.m"
    break;

  case 80: /* rtfStatement: RTFfirstLineIndent  */
#line 357 "rtfGrammar.y"
                                                { int indent; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      indent = 0;
						  else
						      indent = (yyvsp[0].cmd).parameter;
						  GSRTFfirstLineIndent(CTXT, indent); }
#line 2213 "rtfGrammar.tab.m"
    break;

  case 81: /* rtfStatement: RTFleftIndent  */
#line 364 "rtfGrammar.y"
                                                { int indent; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      indent = 0;
						  else
						      indent = (yyvsp[0].cmd).parameter;
						  GSRTFleftIndent(CTXT, indent);}
#line 2225 "rtfGrammar.tab.m"
    break;

  case 82: /* rtfStatement: RTFrightIndent  */
#line 371 "rtfGrammar.y"
                                                { int indent; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      indent = 0;
						  else
						      indent = (yyvsp[0].cmd).parameter;
						  GSRTFrightIndent(CTXT, indent);}
#line 2237 "rtfGrammar.tab.m"
    break;

  case 83: /* rtfStatement: RTFtabstop  */
#line 378 "rtfGrammar.y"
                                                { int location; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      location = 0;
						  else
						      location = (yyvsp[0].cmd).parameter;
						  GSRTFtabstop(CTXT, location);}
#line 2249 "rtfGrammar.tab.m"
    break;

  case 84: /* rtfStatement: RTFalignCenter  */
#line 385 "rtfGrammar.y"
                                                { GSRTFalignCenter(CTXT); }
#line 2255 "rtfGrammar.tab.m"
    break;

  case 85: /* rtfStatement: RTFalignJustified  */
#line 386 "rtfGrammar.y"
                                                { GSRTFalignJustified(CTXT); }
#line 2261 "rtfGrammar.tab.m"
    break;

  case 86: /* rtfStatement: RTFalignLeft  */
#line 387 "rtfGrammar.y"
                                                { GSRTFalignLeft(CTXT); }
#line 2267 "rtfGrammar.tab.m"
    break;

  case 87: /* rtfStatement: RTFalignRight  */
#line 388 "rtfGrammar.y"
                                                { GSRTFalignRight(CTXT); }
#line 2273 "rtfGrammar.tab.m"
    break;

  case 88: /* rtfStatement: RTFspaceAbove  */
#line 389 "rtfGrammar.y"
                                                { int space; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      space = 0;
						  else
						      space = (yyvsp[0].cmd).parameter;
						  GSRTFspaceAbove(CTXT, space); }
#line 2285 "rtfGrammar.tab.m"
    break;

  case 89: /* rtfStatement: RTFlineSpace  */
#line 396 "rtfGrammar.y"
                                                { GSRTFlineSpace(CTXT, (yyvsp[0].cmd).parameter); }
#line 2291 "rtfGrammar.tab.m"
    break;

  case 90: /* rtfStatement: RTFdefaultParagraph  */
#line 397 "rtfGrammar.y"
                                                { GSRTFdefaultParagraph(CTXT); }
#line 2297 "rtfGrammar.tab.m"
    break;

  case 91: /* rtfStatement: RTFstyle  */
#line 398 "rtfGrammar.y"
                                                { GSRTFstyle(CTXT, (yyvsp[0].cmd).parameter); }
#line 2303 "rtfGrammar.tab.m"
    break;

  case 92: /* rtfStatement: RTFcolorbg  */
#line 399 "rtfGrammar.y"
                                                { int color; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      color = 0;
						  else
						      color = (yyvsp[0].cmd).parameter;
						  GSRTFcolorbg(CTXT, color); }
#line 2315 "rtfGrammar.tab.m"
    break;

  case 93: /* rtfStatement: RTFcolorfg  */
#line 406 "rtfGrammar.y"
                                                { int color; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      color = 0;
						  else
						      color = (yyvsp[0].cmd).parameter;
						  GSRTFcolorfg(CTXT, color); }
#line 2327 "rtfGrammar.tab.m"
    break;

  case 94: /* rtfStatement: RTFunderlinecolor  */
#line 413 "rtfGrammar.y"
                                                { int color; 
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      color = 0;
						  else
						      color = (yyvsp[0].cmd).parameter;
						  GSRTFunderlinecolor(CTXT, color); }
#line 2339 "rtfGrammar.tab.m"
    break;

  case 95: /* rtfStatement: RTFsubscript  */
#line 420 "rtfGrammar.y"
                                                { int script;
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      script = 6;
						  else
						      script = (yyvsp[0].cmd).parameter;
						  GSRTFsubscript(CTXT, script); }
#line 2351 "rtfGrammar.tab.m"
    break;

  case 96: /* rtfStatement: RTFsuperscript  */
#line 427 "rtfGrammar.y"
                                                { int script;
		
		                                  if ((yyvsp[0].cmd).isEmpty)
						      script = 6;
						  else
						      script = (yyvsp[0].cmd).parameter;
						  GSRTFsuperscript(CTXT, script); }
#line 2363 "rtfGrammar.tab.m"
    break;

  case 97: /* rtfStatement: RTFbold  */
#line 434 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFbold(CTXT, on); }
#line 2375 "rtfGrammar.tab.m"
    break;

  case 98: /* rtfStatement: RTFitalic  */
#line 441 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFitalic(CTXT, on); }
#line 2387 "rtfGrammar.tab.m"
    break;

  case 99: /* rtfStatement: RTFunderline  */
#line 448 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleSingle | NSUnderlinePatternSolid); }
#line 2399 "rtfGrammar.tab.m"
    break;

  case 100: /* rtfStatement: RTFunderlineDot  */
#line 455 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleSingle | NSUnderlinePatternDot); }
#line 2411 "rtfGrammar.tab.m"
    break;

  case 101: /* rtfStatement: RTFunderlineDash  */
#line 462 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleSingle | NSUnderlinePatternDash); }
#line 2423 "rtfGrammar.tab.m"
    break;

  case 102: /* rtfStatement: RTFunderlineDashDot  */
#line 469 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleSingle | NSUnderlinePatternDashDot); }
#line 2435 "rtfGrammar.tab.m"
    break;

  case 103: /* rtfStatement: RTFunderlineDashDotDot  */
#line 476 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleSingle | NSUnderlinePatternDashDotDot); }
#line 2447 "rtfGrammar.tab.m"
    break;

  case 104: /* rtfStatement: RTFunderlineDouble  */
#line 483 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleDouble | NSUnderlinePatternSolid); }
#line 2459 "rtfGrammar.tab.m"
    break;

  case 105: /* rtfStatement: RTFunderlineStop  */
#line 490 "rtfGrammar.y"
                                { GSRTFunderline(CTXT, NO, NSUnderlineStyleNone); }
#line 2465 "rtfGrammar.tab.m"
    break;

  case 106: /* rtfStatement: RTFunderlineThick  */
#line 491 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleThick | NSUnderlinePatternSolid); }
#line 2477 "rtfGrammar.tab.m"
    break;

  case 107: /* rtfStatement: RTFunderlineThickDot  */
#line 498 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleThick | NSUnderlinePatternDot); }
#line 2489 "rtfGrammar.tab.m"
    break;

  case 108: /* rtfStatement: RTFunderlineThickDash  */
#line 505 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleThick | NSUnderlinePatternDash); }
#line 2501 "rtfGrammar.tab.m"
    break;

  case 109: /* rtfStatement: RTFunderlineThickDashDot  */
#line 512 "rtfGrammar.y"
                                                        { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleThick | NSUnderlinePatternDashDot); }
#line 2513 "rtfGrammar.tab.m"
    break;

  case 110: /* rtfStatement: RTFunderlineThickDashDotDot  */
#line 519 "rtfGrammar.y"
                                                    { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleThick | NSUnderlinePatternDashDotDot); }
#line 2525 "rtfGrammar.tab.m"
    break;

  case 111: /* rtfStatement: RTFunderlineWord  */
#line 526 "rtfGrammar.y"
                                                { BOOL on;

		                                  if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
						      on = YES;
						  else
						      on = NO;
						  GSRTFunderline(CTXT, on, NSUnderlineStyleSingle | NSUnderlinePatternSolid | NSUnderlineByWordMask); }
#line 2537 "rtfGrammar.tab.m"
    break;

  case 112: /* rtfStatement: RTFstrikethrough  */
#line 533 "rtfGrammar.y"
                                {   NSInteger style;
   if ((yyvsp[0].cmd).isEmpty || (yyvsp[0].cmd).parameter)
     style = NSUnderlineStyleSingle | NSUnderlinePatternSolid;
   else
     style = NSUnderlineStyleNone;
   GSRTFstrikethrough(CTXT, style); }
#line 2548 "rtfGrammar.tab.m"
    break;

  case 113: /* rtfStatement: RTFstrikethroughDouble  */
#line 539 "rtfGrammar.y"
                                { GSRTFstrikethrough(CTXT, NSUnderlineStyleDouble | NSUnderlinePatternSolid); }
#line 2554 "rtfGrammar.tab.m"
    break;

  case 114: /* rtfStatement: RTFunichar  */
#line 540 "rtfGrammar.y"
                                                { GSRTFunicode(CTXT, (yyvsp[0].cmd).parameter); }
#line 2560 "rtfGrammar.tab.m"
    break;

  case 115: /* rtfStatement: RTFplain  */
#line 541 "rtfGrammar.y"
                                                { GSRTFdefaultCharacterStyle(CTXT); }
#line 2566 "rtfGrammar.tab.m"
    break;

  case 116: /* rtfStatement: RTFparagraph  */
#line 542 "rtfGrammar.y"
                                                { GSRTFparagraph(CTXT); }
#line 2572 "rtfGrammar.tab.m"
    break;

  case 117: /* rtfStatement: RTFrow  */
#line 543 "rtfGrammar.y"
                                                { GSRTFparagraph(CTXT); }
#line 2578 "rtfGrammar.tab.m"
    break;

  case 118: /* rtfStatement: RTFreadOnly  */
#line 544 "rtfGrammar.y"
                                                { GSRTFreadOnly(CTXT, (yyvsp[0].cmd).isEmpty ? 1 : (yyvsp[0].cmd).parameter); }
#line 2584 "rtfGrammar.tab.m"
    break;

  case 119: /* rtfStatement: RTFOtherStatement  */
#line 545 "rtfGrammar.y"
                                                { GSRTFgenericRTFcommand(CTXT, (yyvsp[0].cmd)); 
		                                  free((void*)(yyvsp[0].cmd).name); }
#line 2591 "rtfGrammar.tab.m"
    break;

  case 124: /* $@17: %empty  */
#line 564 "rtfGrammar.y"
                                                                                        { GSRTFopenBlock(CTXT, YES); }
#line 2597 "rtfGrammar.tab.m"
    break;

  case 125: /* $@18: %empty  */
#line 564 "rtfGrammar.y"
                                                                                                                                      { GSRTFcloseBlock(CTXT, YES); }
#line 2603 "rtfGrammar.tab.m"
    break;

  case 126: /* rtfNeXTGraphic: '{' RTFNeXTGraphic RTFtext RTFNeXTGraphicWidth RTFNeXTGraphicHeight '}' $@17 rtfIngredients $@18  */
#line 565 "rtfGrammar.y"
                {
			GSRTFNeXTGraphic (CTXT, (yyvsp[-6].text), (yyvsp[-5].cmd).parameter, (yyvsp[-4].cmd).parameter);
		}
#line 2611 "rtfGrammar.tab.m"
    break;

  case 127: /* $@19: %empty  */
#line 579 "rtfGrammar.y"
                                                                                                                             { GSRTFopenBlock(CTXT, YES); }
#line 2617 "rtfGrammar.tab.m"
    break;

  case 128: /* $@20: %empty  */
#line 579 "rtfGrammar.y"
                                                                                                                                                                           { GSRTFcloseBlock(CTXT, YES); }
#line 2623 "rtfGrammar.tab.m"
    break;

  case 129: /* rtfNeXTHelpLink: '{' RTFNeXTHelpLink RTFNeXTmarkername RTFtext RTFNeXTlinkFilename RTFtext RTFNeXTlinkMarkername RTFtext '}' $@19 rtfIngredients $@20  */
#line 580 "rtfGrammar.y"
                {
			GSRTFNeXTHelpLink (CTXT, (yyvsp[-10].cmd).parameter, (yyvsp[-8].text), (yyvsp[-6].text), (yyvsp[-4].text));
		}
#line 2631 "rtfGrammar.tab.m"
    break;

  case 130: /* $@21: %empty  */
#line 593 "rtfGrammar.y"
                                                                       { GSRTFopenBlock(CTXT, YES); }
#line 2637 "rtfGrammar.tab.m"
    break;

  case 131: /* $@22: %empty  */
#line 593 "rtfGrammar.y"
                                                                                                                     { GSRTFcloseBlock(CTXT, YES); }
#line 2643 "rtfGrammar.tab.m"
    break;

  case 132: /* rtfNeXTHelpMarker: '{' RTFNeXTHelpMarker RTFNeXTmarkername RTFtext '}' $@21 rtfIngredients $@22  */
#line 594 "rtfGrammar.y"
                {
			GSRTFNeXTHelpMarker (CTXT, (yyvsp[-6].cmd).parameter, (yyvsp[-4].text));
		}
#line 2651 "rtfGrammar.tab.m"
    break;

  case 137: /* rtfFonts: rtfFonts '{' rtfFontStatement rtfBlock RTFtext '}'  */
#line 609 "rtfGrammar.y"
                    { free((void *)(yyvsp[-1].text));}
#line 2657 "rtfGrammar.tab.m"
    break;

  case 138: /* rtfFontStatement: RTFfont rtfFontFamily rtfFontAttrs RTFtext  */
#line 614 "rtfGrammar.y"
                                                                        { GSRTFregisterFont(CTXT, (yyvsp[0].text), (yyvsp[-2].number), (yyvsp[-3].cmd).parameter);
                                                          free((void *)(yyvsp[0].text)); }
#line 2664 "rtfGrammar.tab.m"
    break;

  case 139: /* rtfFontStatement: RTFfont RTFfamilyBiDi rtfFontFamily rtfFontAttrs RTFtext  */
#line 617 "rtfGrammar.y"
                                                                                        { GSRTFregisterFont(CTXT, (yyvsp[0].text), (yyvsp[-2].number), (yyvsp[-4].cmd).parameter);
                                                          free((void *)(yyvsp[0].text)); }
#line 2671 "rtfGrammar.tab.m"
    break;

  case 140: /* rtfFontStatement: RTFOtherStatement RTFfont RTFfamilyBiDi rtfFontFamily rtfFontAttrs RTFtext  */
#line 620 "rtfGrammar.y"
                                                                                                        { GSRTFregisterFont(CTXT, (yyvsp[0].text), (yyvsp[-2].number), (yyvsp[-4].cmd).parameter);
                                                          free((void *)(yyvsp[0].text)); }
#line 2678 "rtfGrammar.tab.m"
    break;

  case 147: /* rtfFontFamily: RTFfamilyNil  */
#line 634 "rtfGrammar.y"
                                        { (yyval.number) = RTFfamilyNil - RTFfamilyNil; }
#line 2684 "rtfGrammar.tab.m"
    break;

  case 148: /* rtfFontFamily: RTFfamilyRoman  */
#line 635 "rtfGrammar.y"
                                        { (yyval.number) = RTFfamilyRoman - RTFfamilyNil; }
#line 2690 "rtfGrammar.tab.m"
    break;

  case 149: /* rtfFontFamily: RTFfamilySwiss  */
#line 636 "rtfGrammar.y"
                                        { (yyval.number) = RTFfamilySwiss - RTFfamilyNil; }
#line 2696 "rtfGrammar.tab.m"
    break;

  case 150: /* rtfFontFamily: RTFfamilyModern  */
#line 637 "rtfGrammar.y"
                                        { (yyval.number) = RTFfamilyModern - RTFfamilyNil; }
#line 2702 "rtfGrammar.tab.m"
    break;

  case 151: /* rtfFontFamily: RTFfamilyScript  */
#line 638 "rtfGrammar.y"
                                        { (yyval.number) = RTFfamilyScript - RTFfamilyNil; }
#line 2708 "rtfGrammar.tab.m"
    break;

  case 152: /* rtfFontFamily: RTFfamilyDecor  */
#line 639 "rtfGrammar.y"
                                        { (yyval.number) = RTFfamilyDecor - RTFfamilyNil; }
#line 2714 "rtfGrammar.tab.m"
    break;

  case 153: /* rtfFontFamily: RTFfamilyTech  */
#line 640 "rtfGrammar.y"
                                        { (yyval.number) = RTFfamilyTech - RTFfamilyNil; }
#line 2720 "rtfGrammar.tab.m"
    break;

  case 157: /* rtfColorStatement: RTFred RTFgreen RTFblue RTFtext  */
#line 657 "rtfGrammar.y"
                     { 
		       GSRTFaddColor(CTXT, (yyvsp[-3].cmd).parameter, (yyvsp[-2].cmd).parameter, (yyvsp[-1].cmd).parameter);
		       free((void *)(yyvsp[0].text));
		     }
#line 2729 "rtfGrammar.tab.m"
    break;

  case 158: /* rtfColorStatement: RTFtext  */
#line 662 "rtfGrammar.y"
                     { 
		       GSRTFaddDefaultColor(CTXT);
		       free((void *)(yyvsp[0].text));
		     }
#line 2738 "rtfGrammar.tab.m"
    break;


#line 2742 "rtfGrammar.tab.m"

      default: break;
    }
  /* User semantic actions sometimes alter yychar, and that requires
     that yytoken be updated with the new translation.  We take the
     approach of translating immediately before every use of yytoken.
     One alternative is translating here after every semantic action,
     but that translation would be missed if the semantic action invokes
     YYABORT, YYACCEPT, or YYERROR immediately after altering yychar or
     if it invokes YYBACKUP.  In the case of YYABORT or YYACCEPT, an
     incorrect destructor might then be invoked immediately.  In the
     case of YYERROR or YYBACKUP, subsequent parser actions might lead
     to an incorrect destructor call or verbose syntax error message
     before the lookahead is translated.  */
  YY_SYMBOL_PRINT ("-> $$ =", YY_CAST (yysymbol_kind_t, yyr1[yyn]), &yyval, &yyloc);

  YYPOPSTACK (yylen);
  yylen = 0;

  *++yyvsp = yyval;

  /* Now 'shift' the result of the reduction.  Determine what state
     that goes to, based on the state we popped back to and the rule
     number reduced by.  */
  {
    const int yylhs = yyr1[yyn] - YYNTOKENS;
    const int yyi = yypgoto[yylhs] + *yyssp;
    yystate = (0 <= yyi && yyi <= YYLAST && yycheck[yyi] == *yyssp
               ? yytable[yyi]
               : yydefgoto[yylhs]);
  }

  goto yynewstate;


/*--------------------------------------.
| yyerrlab -- here on detecting error.  |
`--------------------------------------*/
yyerrlab:
  /* Make sure we have latest lookahead translation.  See comments at
     user semantic actions for why this is necessary.  */
  yytoken = yychar == YYEMPTY ? YYSYMBOL_YYEMPTY : YYTRANSLATE (yychar);
  /* If not already recovering from an error, report this error.  */
  if (!yyerrstatus)
    {
      ++yynerrs;
      yyerror (ctxt, lctxt, YY_("syntax error"));
    }

  if (yyerrstatus == 3)
    {
      /* If just tried and failed to reuse lookahead token after an
         error, discard it.  */

      if (yychar <= YYEOF)
        {
          /* Return failure if at end of input.  */
          if (yychar == YYEOF)
            YYABORT;
        }
      else
        {
          yydestruct ("Error: discarding",
                      yytoken, &yylval, ctxt, lctxt);
          yychar = YYEMPTY;
        }
    }

  /* Else will try to reuse lookahead token after shifting the error
     token.  */
  goto yyerrlab1;


/*---------------------------------------------------.
| yyerrorlab -- error raised explicitly by YYERROR.  |
`---------------------------------------------------*/
yyerrorlab:
  /* Pacify compilers when the user code never invokes YYERROR and the
     label yyerrorlab therefore never appears in user code.  */
  if (0)
    YYERROR;
  ++yynerrs;

  /* Do not reclaim the symbols of the rule whose action triggered
     this YYERROR.  */
  YYPOPSTACK (yylen);
  yylen = 0;
  YY_STACK_PRINT (yyss, yyssp);
  yystate = *yyssp;
  goto yyerrlab1;


/*-------------------------------------------------------------.
| yyerrlab1 -- common code for both syntax error and YYERROR.  |
`-------------------------------------------------------------*/
yyerrlab1:
  yyerrstatus = 3;      /* Each real token shifted decrements this.  */

  /* Pop stack until we find a state that shifts the error token.  */
  for (;;)
    {
      yyn = yypact[yystate];
      if (!yypact_value_is_default (yyn))
        {
          yyn += YYSYMBOL_YYerror;
          if (0 <= yyn && yyn <= YYLAST && yycheck[yyn] == YYSYMBOL_YYerror)
            {
              yyn = yytable[yyn];
              if (0 < yyn)
                break;
            }
        }

      /* Pop the current state because it cannot handle the error token.  */
      if (yyssp == yyss)
        YYABORT;


      yydestruct ("Error: popping",
                  YY_ACCESSING_SYMBOL (yystate), yyvsp, ctxt, lctxt);
      YYPOPSTACK (1);
      yystate = *yyssp;
      YY_STACK_PRINT (yyss, yyssp);
    }

  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  *++yyvsp = yylval;
  YY_IGNORE_MAYBE_UNINITIALIZED_END


  /* Shift the error token.  */
  YY_SYMBOL_PRINT ("Shifting", YY_ACCESSING_SYMBOL (yyn), yyvsp, yylsp);

  yystate = yyn;
  goto yynewstate;


/*-------------------------------------.
| yyacceptlab -- YYACCEPT comes here.  |
`-------------------------------------*/
yyacceptlab:
  yyresult = 0;
  goto yyreturnlab;


/*-----------------------------------.
| yyabortlab -- YYABORT comes here.  |
`-----------------------------------*/
yyabortlab:
  yyresult = 1;
  goto yyreturnlab;


/*-----------------------------------------------------------.
| yyexhaustedlab -- YYNOMEM (memory exhaustion) comes here.  |
`-----------------------------------------------------------*/
yyexhaustedlab:
  yyerror (ctxt, lctxt, YY_("memory exhausted"));
  yyresult = 2;
  goto yyreturnlab;


/*----------------------------------------------------------.
| yyreturnlab -- parsing is finished, clean up and return.  |
`----------------------------------------------------------*/
yyreturnlab:
  if (yychar != YYEMPTY)
    {
      /* Make sure we have latest lookahead translation.  See comments at
         user semantic actions for why this is necessary.  */
      yytoken = YYTRANSLATE (yychar);
      yydestruct ("Cleanup: discarding lookahead",
                  yytoken, &yylval, ctxt, lctxt);
    }
  /* Do not reclaim the symbols of the rule whose action triggered
     this YYABORT or YYACCEPT.  */
  YYPOPSTACK (yylen);
  YY_STACK_PRINT (yyss, yyssp);
  while (yyssp != yyss)
    {
      yydestruct ("Cleanup: popping",
                  YY_ACCESSING_SYMBOL (+*yyssp), yyvsp, ctxt, lctxt);
      YYPOPSTACK (1);
    }
#ifndef yyoverflow
  if (yyss != yyssa)
    YYSTACK_FREE (yyss);
#endif

  return yyresult;
}

#line 674 "rtfGrammar.y"


/*	some C code here	*/

