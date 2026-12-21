-- Transactions: changes are only visible permanently after COMMIT.
-- Try it in ./scripts/db-shell.sh line by line (the shell starts in autocommit mode).
SET AUTOCOMMIT FALSE;

UPDATE departures SET delay_minutes = 30, status = 'DELAYED' WHERE train_number = 'RE 1';
SELECT train_number, delay_minutes, status FROM departures WHERE train_number = 'RE 1';

ROLLBACK;   -- undo: RE 1 is back to its original values
SELECT train_number, delay_minutes, status FROM departures WHERE train_number = 'RE 1';

SET AUTOCOMMIT TRUE;
