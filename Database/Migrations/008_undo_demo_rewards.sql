-- =====================================================================================
-- 008_undo_demo_rewards.sql — removes ONLY what 008_demo_rewards_customers.sql added
--   (claims whose ClientRequestId starts with 'demo008-') and puts wallets / shop dues back.
-- Real claims made in the app are not touched. Existing tables only. One transaction.
-- After this, you can run 008_demo_rewards_customers.sql again.
-- If any of those demo points were already spent on a redemption, nothing is removed.
-- =====================================================================================
SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;
START TRANSACTION;

SET @n = (SELECT COUNT(*) FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%');
SET @used = (SELECT COUNT(*) FROM RedemptionBatchAllocations a JOIN PointBatches b ON b.PointBatchId = a.PointBatchId
             WHERE (b.SourceType = 'Purchase' AND b.SourceId IN (SELECT RewardTransactionId FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%'))
                OR (b.SourceType = 'ScratchCard' AND b.SourceId IN (SELECT s.ScratchCardId FROM ScratchCards s JOIN RewardTransactions t ON t.RewardTransactionId = s.RewardTransactionId WHERE t.ClientRequestId LIKE 'demo008-%')));
SET @ok = IF(@n > 0 AND @used = 0, 1, 0);
SELECT IF(@ok = 1, CONCAT('OK — removing ', @n, ' demo claims'), IF(@n = 0, 'NOTHING TO REMOVE — 008 demo data not found', 'STOPPED — some demo points were already redeemed')) AS undo_status;

-- 1. take the demo points back out of the wallets
UPDATE Wallets w
JOIN (SELECT b.UserId,
             SUM(IF(b.Status = 'Available', b.PointsRemaining, 0)) AS av,
             SUM(IF(b.Status = 'Locked',    b.PointsRemaining, 0)) AS lk,
             SUM(b.PointsEarned) AS er
      FROM PointBatches b
      WHERE (b.SourceType = 'Purchase' AND b.SourceId IN (SELECT RewardTransactionId FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%'))
         OR (b.SourceType = 'ScratchCard' AND b.SourceId IN (SELECT s.ScratchCardId FROM ScratchCards s JOIN RewardTransactions t ON t.RewardTransactionId = s.RewardTransactionId WHERE t.ClientRequestId LIKE 'demo008-%'))
      GROUP BY b.UserId) x ON x.UserId = w.UserId
SET w.AvailablePoints = GREATEST(0, w.AvailablePoints - x.av),
    w.LockedPoints    = GREATEST(0, w.LockedPoints - x.lk),
    w.LifetimeEarned  = GREATEST(0, w.LifetimeEarned - x.er),
    w.UpdatedAt       = NOW()
WHERE @ok = 1;

-- 2. take the demo dues back off the two shops
UPDATE MerchantLoyaltyAccounts a
JOIN (SELECT BusinessId, SUM(MerchantLiability) AS s FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%' GROUP BY BusinessId) x ON x.BusinessId = a.BusinessId
SET a.OutstandingAmount = GREATEST(0, a.OutstandingAmount - x.s),
    a.OutstandingSince  = IF(a.OutstandingAmount - x.s <= 0, NULL, a.OutstandingSince)
WHERE @ok = 1;

-- 3. notifications the demo created (customer + shop owner)
DELETE n FROM Notifications n
JOIN RewardTransactions t ON t.RewardTransactionId = n.ReferenceId AND t.ClientRequestId LIKE 'demo008-%'
JOIN Businesses b ON b.BusinessId = t.BusinessId
WHERE @ok = 1
  AND ((n.ReferenceType = 'RewardTransaction' AND n.Type IN ('PointsEarned', 'RewardClaim') AND n.UserId IN (t.UserId, b.OwnerUserId))
    OR (n.ReferenceType = 'Wallet' AND n.Type = 'PointsAvailable' AND n.UserId = t.UserId));

-- 4. points history and shop ledger lines
DELETE FROM PointLedger WHERE @ok = 1 AND ReferenceType = 'ScratchCard'
  AND ReferenceId IN (SELECT s.ScratchCardId FROM ScratchCards s JOIN RewardTransactions t ON t.RewardTransactionId = s.RewardTransactionId WHERE t.ClientRequestId LIKE 'demo008-%');
DELETE FROM PointLedger WHERE @ok = 1 AND ReferenceType = 'RewardTransaction'
  AND ReferenceId IN (SELECT RewardTransactionId FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%');
DELETE FROM MerchantLedger WHERE @ok = 1 AND ReferenceType = 'RewardTransaction'
  AND ReferenceId IN (SELECT RewardTransactionId FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%');

-- 5. point batches, scratch cards, claims (claim history rows are removed with the claim)
DELETE FROM PointBatches WHERE @ok = 1 AND SourceType = 'ScratchCard'
  AND SourceId IN (SELECT s.ScratchCardId FROM ScratchCards s JOIN RewardTransactions t ON t.RewardTransactionId = s.RewardTransactionId WHERE t.ClientRequestId LIKE 'demo008-%');
DELETE FROM PointBatches WHERE @ok = 1 AND SourceType = 'Purchase'
  AND SourceId IN (SELECT RewardTransactionId FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%');
DELETE s FROM ScratchCards s JOIN RewardTransactions t ON t.RewardTransactionId = s.RewardTransactionId
  WHERE @ok = 1 AND t.ClientRequestId LIKE 'demo008-%';
DELETE FROM RewardTransactionActions WHERE @ok = 1
  AND RewardTransactionId IN (SELECT RewardTransactionId FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%');
DELETE FROM RewardTransactions WHERE @ok = 1 AND ClientRequestId LIKE 'demo008-%';

COMMIT;

SELECT COUNT(*) AS demo_claims_left FROM RewardTransactions WHERE ClientRequestId LIKE 'demo008-%';
