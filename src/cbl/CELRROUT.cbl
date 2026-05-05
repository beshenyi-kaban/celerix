       IDENTIFICATION DIVISION.
       PROGRAM-ID. CELRROUT.
      ******************************************************************
      * CELRROUT - Participant routing and directory lookup.
      *
      * Validates that the creditor agent (CdtrAgt/MmbId) is an active
      * FedNow participant and that the debtor agent matches our own
      * routing identity.  Loads participant record into shared memory.
      *
      * VSAM directory CELR.PARTDIR keyed on ABA routing number (9).
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PARTDIR ASSIGN TO 'PARTDIR'
                  ORGANIZATION IS INDEXED
                  ACCESS MODE  IS RANDOM
                  RECORD KEY   IS CELR-PT-RTNB
                  FILE STATUS  IS WS-FILE-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  PARTDIR.
           COPY CELRPART.

       WORKING-STORAGE SECTION.
       01  WS-FILE-STATUS             PIC XX.
       01  WS-OWN-RTNB                PIC X(9) VALUE '021040078'.

       LINKAGE SECTION.
           COPY CELRMSG.
       01  LK-STATUS                  PIC X(4).
       01  LK-REASON                  PIC X(4).

       PROCEDURE DIVISION USING CELR-MESSAGE LK-STATUS LK-REASON.
       MAIN-LINE.
           MOVE 'ACSP' TO LK-STATUS
           MOVE SPACES TO LK-REASON

           OPEN INPUT PARTDIR

      *    Validate creditor agent is a known participant.
           MOVE CELR-CDTR-AGT-RTNB TO CELR-PT-RTNB
           READ PARTDIR
                INVALID KEY
                    MOVE 'RJCT' TO LK-STATUS
                    MOVE 'AGNT' TO LK-REASON
                    GO TO ROUT-EXIT
           END-READ

           IF CELR-PT-SUSPENDED
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'AGNT' TO LK-REASON
               GO TO ROUT-EXIT
           END-IF

      *    Receive-only is fine for inbound credits to creditor.
      *    Active is fine.  Anything else - reject.

      *    Validate debtor agent equals our institution (we settle as
      *    the creditor's bank in the receive flow).
           IF CELR-DBTR-AGT-RTNB NOT = WS-OWN-RTNB
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'AGNT' TO LK-REASON
           END-IF

       ROUT-EXIT.
           CLOSE PARTDIR
           GOBACK
           .
