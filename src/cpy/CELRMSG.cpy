      ******************************************************************
      * CELRMSG - Internal canonical representation of a pacs.008
      *           customer credit transfer after parsing.
      *
      * All amounts are stored in MINOR UNITS (cents) as PIC S9(15)V99
      * COMP-3.  USD only on the rails.
      *
      * EndToEndId is up to 35 characters per ISO 20022.  We carry the
      * full 35 here; downstream duplicate-detection key uses the first
      * 16 (sufficient given participant ID is also part of the key).
      ******************************************************************
       01  CELR-MESSAGE.
           05  CELR-MSG-HDR.
               10  CELR-MSG-ID            PIC X(35).
               10  CELR-CRE-DT-TM         PIC X(25).
               10  CELR-NB-OF-TXS         PIC 9(4).
               10  CELR-SETTLEMENT-MTHD   PIC X(4).
           05  CELR-TX.
               10  CELR-END-TO-END-ID     PIC X(35).
               10  CELR-TX-ID             PIC X(35).
               10  CELR-INSTR-ID          PIC X(35).
               10  CELR-AMOUNT-CCY        PIC X(3).
               10  CELR-AMOUNT            PIC S9(15)V99 COMP-3.
               10  CELR-ACCEPT-DT-TM      PIC X(25).
           05  CELR-DBTR.
               10  CELR-DBTR-NM           PIC X(70).
               10  CELR-DBTR-AGT-BIC      PIC X(11).
               10  CELR-DBTR-AGT-RTNB     PIC X(9).
               10  CELR-DBTR-ACCT         PIC X(34).
           05  CELR-CDTR.
               10  CELR-CDTR-NM           PIC X(70).
               10  CELR-CDTR-AGT-BIC      PIC X(11).
               10  CELR-CDTR-AGT-RTNB     PIC X(9).
               10  CELR-CDTR-ACCT         PIC X(34).
           05  CELR-RMT-INF               PIC X(140).
           05  CELR-FLAGS.
               10  CELR-RTN-PEND-FLG      PIC X(1).
               10  CELR-CXL-PEND-FLG      PIC X(1).
               10  CELR-DUP-FLG           PIC X(1).
