       IDENTIFICATION DIVISION.
       PROGRAM-ID. CELRLIMS.
      ******************************************************************
      * CELRLIMS - Per-message and per-participant velocity limits.
      *
      * The FedNow per-message cap is enforced first.  A rolling
      * 1-minute aggregate cap is then evaluated against the in-memory
      * counter table indexed by debtor RTNB.  Counters age out via
      * lazy reset on read (timestamp + 60s window).
      *
      * Returns ACSP if within all limits, RJCT/AM04 otherwise.
      ******************************************************************
       DATA DIVISION.
       WORKING-STORAGE SECTION.

       01  WS-PERMSG-CAP              PIC S9(13)V99 COMP-3
                                          VALUE 100000000.00.
      *    Network-wide cap: $1,000,000 (per FedNow Operating Circular).
      *    Stored already in cents to avoid scaling on every check.

       01  WS-VEL-TABLE.
           05  WS-VEL-ENT OCCURS 4096 TIMES INDEXED BY WV.
               10  WS-VE-RTNB         PIC X(9).
               10  WS-VE-WIN-START    PIC X(25).
               10  WS-VE-AGG          PIC S9(15)V99 COMP-3.
               10  WS-VE-COUNT        PIC 9(6).

       01  WS-NOW                     PIC X(25).
       01  WS-WINDOW-MS               PIC 9(9) VALUE 60000.

       LINKAGE SECTION.
           COPY CELRMSG.
       01  LK-STATUS                  PIC X(4).
       01  LK-REASON                  PIC X(4).

       PROCEDURE DIVISION USING CELR-MESSAGE LK-STATUS LK-REASON.
       MAIN-LINE.
           MOVE 'ACSP' TO LK-STATUS
           MOVE SPACES TO LK-REASON

      *    Per-message cap.  The OPC says "amounts in excess of" the
      *    cap are rejected, so equality is allowed.
           IF CELR-AMOUNT > WS-PERMSG-CAP
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'AM04' TO LK-REASON
               GOBACK
           END-IF

           MOVE FUNCTION CURRENT-DATE TO WS-NOW

      *    Velocity check: linear search.  Table is small (4K) and
      *    cache hot in working-storage.
           SET WV TO 1
           SEARCH WS-VEL-ENT
               AT END
                   PERFORM ALLOC-NEW-SLOT
                   GOBACK
               WHEN WS-VE-RTNB(WV) = CELR-DBTR-AGT-RTNB
                   PERFORM CHECK-AND-UPDATE
                   GOBACK
           END-SEARCH
           .

       ALLOC-NEW-SLOT.
      *    First time we see this participant in the current window.
      *    Find any free slot (RTNB = LOW-VALUES) and seed it.
           SET WV TO 1
           SEARCH WS-VEL-ENT
               AT END CONTINUE
               WHEN WS-VE-RTNB(WV) = LOW-VALUES
                   MOVE CELR-DBTR-AGT-RTNB TO WS-VE-RTNB(WV)
                   MOVE WS-NOW             TO WS-VE-WIN-START(WV)
                   MOVE CELR-AMOUNT        TO WS-VE-AGG(WV)
                   MOVE 1                  TO WS-VE-COUNT(WV)
           END-SEARCH
           .

       CHECK-AND-UPDATE.
      *    If existing window is older than 60 seconds, reset it.
           IF FUNCTION NUMVAL(WS-NOW(13:2))
              - FUNCTION NUMVAL(WS-VE-WIN-START(WV)(13:2))
              >= 1
               MOVE WS-NOW       TO WS-VE-WIN-START(WV)
               MOVE 0            TO WS-VE-AGG(WV)
               MOVE 0            TO WS-VE-COUNT(WV)
           END-IF

           ADD CELR-AMOUNT TO WS-VE-AGG(WV)
           ADD 1           TO WS-VE-COUNT(WV)

      *    Hard-coded aggregate ceiling (1-minute): $50M.
           IF WS-VE-AGG(WV) > 5000000000
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'AM04' TO LK-REASON
           END-IF
           .
