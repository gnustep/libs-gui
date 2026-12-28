/* A Bison parser, made by GNU Bison 3.8.2.  */

/* Bison interface for Yacc-like parsers in C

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

/* DO NOT RELY ON FEATURES THAT ARE NOT DOCUMENTED in the manual,
   especially those whose name start with YY_ or yy_.  They are
   private implementation details that can be changed or removed.  */

#ifndef YY_GSRTF_RTFGRAMMAR_TAB_H_INCLUDED
# define YY_GSRTF_RTFGRAMMAR_TAB_H_INCLUDED
/* Debug traces.  */
#ifndef YYDEBUG
# define YYDEBUG 0
#endif
#if YYDEBUG
extern int GSRTFdebug;
#endif

/* Token kinds.  */
#ifndef YYTOKENTYPE
# define YYTOKENTYPE
  enum yytokentype
  {
    YYEMPTY = -2,
    YYEOF = 0,                     /* "end of file"  */
    YYerror = 256,                 /* error  */
    YYUNDEF = 257,                 /* "invalid token"  */
    RTFtext = 258,                 /* RTFtext  */
    RTFstart = 259,                /* RTFstart  */
    RTFansi = 260,                 /* RTFansi  */
    RTFmac = 261,                  /* RTFmac  */
    RTFpc = 262,                   /* RTFpc  */
    RTFpca = 263,                  /* RTFpca  */
    RTFignore = 264,               /* RTFignore  */
    RTFinfo = 265,                 /* RTFinfo  */
    RTFtitle = 266,                /* RTFtitle  */
    RTFsubject = 267,              /* RTFsubject  */
    RTFauthor = 268,               /* RTFauthor  */
    RTFkeywords = 269,             /* RTFkeywords  */
    RTFdoccomm = 270,              /* RTFdoccomm  */
    RTFcompany = 271,              /* RTFcompany  */
    RTFcopyright = 272,            /* RTFcopyright  */
    RTFstylesheet = 273,           /* RTFstylesheet  */
    RTFfootnote = 274,             /* RTFfootnote  */
    RTFheader = 275,               /* RTFheader  */
    RTFfooter = 276,               /* RTFfooter  */
    RTFpict = 277,                 /* RTFpict  */
    RTFplain = 278,                /* RTFplain  */
    RTFparagraph = 279,            /* RTFparagraph  */
    RTFdefaultParagraph = 280,     /* RTFdefaultParagraph  */
    RTFrow = 281,                  /* RTFrow  */
    RTFcell = 282,                 /* RTFcell  */
    RTFtabulator = 283,            /* RTFtabulator  */
    RTFemdash = 284,               /* RTFemdash  */
    RTFendash = 285,               /* RTFendash  */
    RTFemspace = 286,              /* RTFemspace  */
    RTFenspace = 287,              /* RTFenspace  */
    RTFbullet = 288,               /* RTFbullet  */
    RTFfield = 289,                /* RTFfield  */
    RTFfldinst = 290,              /* RTFfldinst  */
    RTFfldalt = 291,               /* RTFfldalt  */
    RTFfldrslt = 292,              /* RTFfldrslt  */
    RTFflddirty = 293,             /* RTFflddirty  */
    RTFfldedit = 294,              /* RTFfldedit  */
    RTFfldlock = 295,              /* RTFfldlock  */
    RTFfldpriv = 296,              /* RTFfldpriv  */
    RTFfttruetype = 297,           /* RTFfttruetype  */
    RTFlquote = 298,               /* RTFlquote  */
    RTFrquote = 299,               /* RTFrquote  */
    RTFldblquote = 300,            /* RTFldblquote  */
    RTFrdblquote = 301,            /* RTFrdblquote  */
    RTFred = 302,                  /* RTFred  */
    RTFgreen = 303,                /* RTFgreen  */
    RTFblue = 304,                 /* RTFblue  */
    RTFcolorbg = 305,              /* RTFcolorbg  */
    RTFcolorfg = 306,              /* RTFcolorfg  */
    RTFunderlinecolor = 307,       /* RTFunderlinecolor  */
    RTFcolortable = 308,           /* RTFcolortable  */
    RTFfont = 309,                 /* RTFfont  */
    RTFfontSize = 310,             /* RTFfontSize  */
    RTFNeXTGraphic = 311,          /* RTFNeXTGraphic  */
    RTFNeXTGraphicWidth = 312,     /* RTFNeXTGraphicWidth  */
    RTFNeXTGraphicHeight = 313,    /* RTFNeXTGraphicHeight  */
    RTFNeXTHelpLink = 314,         /* RTFNeXTHelpLink  */
    RTFNeXTHelpMarker = 315,       /* RTFNeXTHelpMarker  */
    RTFNeXTfilename = 316,         /* RTFNeXTfilename  */
    RTFNeXTmarkername = 317,       /* RTFNeXTmarkername  */
    RTFNeXTlinkFilename = 318,     /* RTFNeXTlinkFilename  */
    RTFNeXTlinkMarkername = 319,   /* RTFNeXTlinkMarkername  */
    RTFpaperWidth = 320,           /* RTFpaperWidth  */
    RTFpaperHeight = 321,          /* RTFpaperHeight  */
    RTFmarginLeft = 322,           /* RTFmarginLeft  */
    RTFmarginRight = 323,          /* RTFmarginRight  */
    RTFmarginTop = 324,            /* RTFmarginTop  */
    RTFmarginButtom = 325,         /* RTFmarginButtom  */
    RTFfirstLineIndent = 326,      /* RTFfirstLineIndent  */
    RTFleftIndent = 327,           /* RTFleftIndent  */
    RTFrightIndent = 328,          /* RTFrightIndent  */
    RTFalignCenter = 329,          /* RTFalignCenter  */
    RTFalignJustified = 330,       /* RTFalignJustified  */
    RTFalignLeft = 331,            /* RTFalignLeft  */
    RTFalignRight = 332,           /* RTFalignRight  */
    RTFlineSpace = 333,            /* RTFlineSpace  */
    RTFspaceAbove = 334,           /* RTFspaceAbove  */
    RTFstyle = 335,                /* RTFstyle  */
    RTFbold = 336,                 /* RTFbold  */
    RTFitalic = 337,               /* RTFitalic  */
    RTFunderline = 338,            /* RTFunderline  */
    RTFunderlineDot = 339,         /* RTFunderlineDot  */
    RTFunderlineDash = 340,        /* RTFunderlineDash  */
    RTFunderlineDashDot = 341,     /* RTFunderlineDashDot  */
    RTFunderlineDashDotDot = 342,  /* RTFunderlineDashDotDot  */
    RTFunderlineDouble = 343,      /* RTFunderlineDouble  */
    RTFunderlineStop = 344,        /* RTFunderlineStop  */
    RTFunderlineThick = 345,       /* RTFunderlineThick  */
    RTFunderlineThickDot = 346,    /* RTFunderlineThickDot  */
    RTFunderlineThickDash = 347,   /* RTFunderlineThickDash  */
    RTFunderlineThickDashDot = 348, /* RTFunderlineThickDashDot  */
    RTFunderlineThickDashDotDot = 349, /* RTFunderlineThickDashDotDot  */
    RTFunderlineWord = 350,        /* RTFunderlineWord  */
    RTFstrikethrough = 351,        /* RTFstrikethrough  */
    RTFstrikethroughDouble = 352,  /* RTFstrikethroughDouble  */
    RTFunichar = 353,              /* RTFunichar  */
    RTFsubscript = 354,            /* RTFsubscript  */
    RTFsuperscript = 355,          /* RTFsuperscript  */
    RTFtabstop = 356,              /* RTFtabstop  */
    RTFfcharset = 357,             /* RTFfcharset  */
    RTFfprq = 358,                 /* RTFfprq  */
    RTFcpg = 359,                  /* RTFcpg  */
    RTFansicpg = 360,              /* RTFansicpg  */
    RTFreadOnly = 361,             /* RTFreadOnly  */
    RTFOtherStatement = 362,       /* RTFOtherStatement  */
    RTFfontListStart = 363,        /* RTFfontListStart  */
    RTFfamilyNil = 364,            /* RTFfamilyNil  */
    RTFfamilyRoman = 365,          /* RTFfamilyRoman  */
    RTFfamilySwiss = 366,          /* RTFfamilySwiss  */
    RTFfamilyModern = 367,         /* RTFfamilyModern  */
    RTFfamilyScript = 368,         /* RTFfamilyScript  */
    RTFfamilyDecor = 369,          /* RTFfamilyDecor  */
    RTFfamilyTech = 370,           /* RTFfamilyTech  */
    RTFfamilyBiDi = 371            /* RTFfamilyBiDi  */
  };
  typedef enum yytokentype yytoken_kind_t;
#endif

/* Value type.  */
#if ! defined YYSTYPE && ! defined YYSTYPE_IS_DECLARED
union YYSTYPE
{
#line 82 "rtfGrammar.y"

	int		number;
	const char	*text;
	RTFcmd		cmd;

#line 186 "rtfGrammar.tab.h"

};
typedef union YYSTYPE YYSTYPE;
# define YYSTYPE_IS_TRIVIAL 1
# define YYSTYPE_IS_DECLARED 1
#endif




int GSRTFparse (void *ctxt, void *lctxt);


#endif /* !YY_GSRTF_RTFGRAMMAR_TAB_H_INCLUDED  */
