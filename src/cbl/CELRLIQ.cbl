       IDENTIFICATION DIVISION.
       PROGRAM-ID. CELRLIQ.
      ******************************************************************
      * CELRLIQ - Settlement-account / liquidity check & posting.
      *
      * Reads the creditor participant's master settlement-account
      * balance, verifies the debit can be applied (i.e. that net
      * position remains within the participant's net-debit cap),
      * then applies the movement and re-writes the row.
      *
      * Returns ACSC on settlement, RJCT/AM04 if liquidity insufficient.
      ******************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.

       EXEC SQL INCLUDE SQLCA END-EXEC.

       01  WS-RTNB                    PIC X(9).
       01  WS-BALANCE                 PIC S9(15)V99 COMP-3.
       01  WS-NET-DEBIT-CAP           PIC S9(15)V99 COMP-3.
       01  WS-NEW-BAL                 PIC S9(15)V99 COMP-3.

       LINKAGE SECTION.
           COPY CELRMSG.
       01  LK-STATUS                  PIC X(4).
       01  LK-REASON                  PIC X(4).

       PROCEDURE DIVISION USING CELR-MESSAGE LK-STATUS LK-REASON.
       MAIN-LINE.
           MOVE 'ACSC' TO LK-STATUS
           MOVE SPACES TO LK-REASON

      *    On a credit transfer the receiving (creditor) participant's
      *    account is credited; the sending participant is debited.
      *    Both legs net to zero across the system.
           MOVE CELR-DBTR-AGT-RTNB TO WS-RTNB

           EXEC SQL
               SELECT BALANCE, NET_DEBIT_CAP
                 INTO :WS-BALANCE, :WS-NET-DEBIT-CAP
                 FROM SETTLE_ACCT
                WHERE RTNB = :WS-RTNB
                  FOR UPDATE
           END-EXEC

           IF SQLCODE NOT = 0
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'AM04' TO LK-REASON
               GOBACK
           END-IF

      *    Liquidity check: post-debit balance must remain at or above
      *    the negative net-debit cap.  E.g. cap = 5,000,000 means we
      *    permit net debit position down to -5,000,000.
           COMPUTE WS-NEW-BAL = WS-BALANCE - CELR-AMOUNT

           IF WS-NEW-BAL < (0 - WS-NET-DEBIT-CAP)
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'AM04' TO LK-REASON
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF

      *    Apply debit to the sender, credit to the receiver.
           EXEC SQL
               UPDATE SETTLE_ACCT
                  SET BALANCE = BALANCE - :CELR-AMOUNT
                WHERE RTNB = :WS-RTNB
           END-EXEC

           MOVE CELR-CDTR-AGT-RTNB TO WS-RTNB
           EXEC SQL
               UPDATE SETTLE_ACCT
                  SET BALANCE = BALANCE + :CELR-AMOUNT
                WHERE RTNB = :WS-RTNB
           END-EXEC

           IF SQLCODE NOT = 0
      *        Best-effort recovery; the prior debit will be reversed
      *        by the nightly recon job if not committed here.
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'AM04' TO LK-REASON
               GOBACK
           END-IF

           EXEC SQL COMMIT END-EXEC
           GOBACK
           .
