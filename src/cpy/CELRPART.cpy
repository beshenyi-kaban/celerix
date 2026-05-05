      ******************************************************************
      * CELRPART - Participant directory record (FedNow PMD subset).
      * Loaded from VSAM KSDS keyed on routing number.
      ******************************************************************
       01  CELR-PARTICIPANT.
           05  CELR-PT-RTNB           PIC X(9).
           05  CELR-PT-BIC            PIC X(11).
           05  CELR-PT-NAME           PIC X(70).
           05  CELR-PT-STATUS         PIC X(2).
              88  CELR-PT-ACTIVE                  VALUE 'AC'.
              88  CELR-PT-RECEIVE-ONLY            VALUE 'RO'.
              88  CELR-PT-SUSPENDED               VALUE 'SU'.
           05  CELR-PT-SETTLE-ACCT    PIC X(15).
           05  CELR-PT-MSG-LIMIT      PIC S9(13)V99 COMP-3.
           05  CELR-PT-VEL-LIMIT      PIC S9(13)V99 COMP-3.
           05  CELR-PT-LAST-UPDT      PIC X(25).
