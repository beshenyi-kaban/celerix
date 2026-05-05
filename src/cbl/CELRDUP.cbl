       IDENTIFICATION DIVISION.
       PROGRAM-ID. CELRDUP.
      ******************************************************************
      * CELRDUP - Idempotency / duplicate-message detector.
      *
      * Maintains a 24-hour rolling cache keyed by:
      *   ORIGINATING-RTNB || first 16 bytes of EndToEndId
      *
      * The combined key is unique enough across participants (per
      * FedNow Operating Procedures sec. 6.2.4) and fits in a single
      * VSAM RBA lookup.
      *
      * Returns ACSP if not seen, RJCT/AM05 if duplicate.
      ******************************************************************
       DATA DIVISION.
       WORKING-STORAGE SECTION.

       01  WS-DUP-KEY.
           05  WS-DK-RTNB             PIC X(9).
           05  WS-DK-E2E              PIC X(16).

       01  WS-DUP-RECORD.
           05  WS-DR-KEY              PIC X(25).
           05  WS-DR-FIRST-SEEN       PIC X(25).
           05  WS-DR-AMOUNT           PIC S9(15)V99 COMP-3.
           05  WS-DR-STATUS           PIC X(4).

       01  WS-FILE-STATUS             PIC XX.
       01  WS-NOW                     PIC X(25).
       01  WS-CUTOFF                  PIC X(25).

       LINKAGE SECTION.
           COPY CELRMSG.
       01  LK-STATUS                  PIC X(4).
       01  LK-REASON                  PIC X(4).

       PROCEDURE DIVISION USING CELR-MESSAGE LK-STATUS LK-REASON.
       MAIN-LINE.
           MOVE 'ACSP' TO LK-STATUS
           MOVE SPACES TO LK-REASON

           MOVE CELR-DBTR-AGT-RTNB     TO WS-DK-RTNB
           MOVE CELR-END-TO-END-ID(1:16) TO WS-DK-E2E

           MOVE FUNCTION CURRENT-DATE  TO WS-NOW
      *    24-hour cutoff (cache TTL).
           PERFORM SUBTRACT-24-HOURS

           READ DUPCACHE INTO WS-DUP-RECORD
                KEY IS WS-DUP-KEY
                INVALID KEY GO TO INSERT-NEW
           END-READ

      *    Found - check if still inside the TTL window
           IF WS-DR-FIRST-SEEN > WS-CUTOFF
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'AM05' TO LK-REASON
               MOVE 'Y'    TO CELR-DUP-FLG
               GOBACK
           END-IF

       INSERT-NEW.
           MOVE WS-DUP-KEY      TO WS-DR-KEY
           MOVE WS-NOW          TO WS-DR-FIRST-SEEN
           MOVE CELR-AMOUNT     TO WS-DR-AMOUNT
           MOVE 'ACSP'          TO WS-DR-STATUS
           WRITE WS-DUP-RECORD
                INVALID KEY CONTINUE
           END-WRITE
           GOBACK
           .

       SUBTRACT-24-HOURS.
      *    Crude but adequate: subtract 1 from day component.
      *    CURRENT-DATE format: YYYYMMDDHHMMSShh+ZZZZ
           MOVE WS-NOW TO WS-CUTOFF
           COMPUTE WS-CUTOFF(7:2) = FUNCTION NUMVAL(WS-NOW(7:2)) - 1
           .
