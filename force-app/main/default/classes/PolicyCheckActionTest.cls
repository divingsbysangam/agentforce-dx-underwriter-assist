/**
 * Tests for PolicyCheckAction: per-rule pass, fail, boundary and no-data results.
 */
@IsTest
private class PolicyCheckActionTest {

    private static PolicyCheckAction.Response checkOne(Decimal creditScore, Decimal debtToIncome) {
        List<Loan_Application__c> applications = TestDataFactory.createLoanApplications(1, creditScore, debtToIncome, true);
        PolicyCheckAction.Request req = new PolicyCheckAction.Request();
        req.applicationName = TestDataFactory.namesOf(applications)[0];
        Test.startTest();
        PolicyCheckAction.Response res = PolicyCheckAction.execute(new List<PolicyCheckAction.Request>{ req })[0];
        Test.stopTest();
        return res;
    }

    @IsTest
    static void shouldFailBothRules_WhenDemoValues() {
        PolicyCheckAction.Response res = checkOne(655, 47.9);
        Assert.isTrue(res.isSuccess, 'Check should run');
        Assert.areEqual('FAIL', res.debtToIncomeResult, '47.9 is above 43');
        Assert.areEqual('FAIL', res.creditScoreResult, '655 is below 680');
        Assert.areEqual(2, res.rulesFailed, 'Both rules fail');
    }

    @IsTest
    static void shouldPassBothRules_WhenAtBoundaries() {
        PolicyCheckAction.Response res = checkOne(PolicyCheckAction.MIN_CREDIT_SCORE, PolicyCheckAction.MAX_DEBT_TO_INCOME);
        Assert.areEqual('PASS', res.debtToIncomeResult, 'Exactly 43 passes');
        Assert.areEqual('PASS', res.creditScoreResult, 'Exactly 680 passes');
        Assert.areEqual(0, res.rulesFailed, 'No rules fail');
    }

    @IsTest
    static void shouldFail_WhenJustOverBoundaries() {
        PolicyCheckAction.Response res = checkOne(679, 43.01);
        Assert.areEqual('FAIL', res.debtToIncomeResult, '43.01 fails');
        Assert.areEqual('FAIL', res.creditScoreResult, '679 fails');
    }

    @IsTest
    static void shouldReportNoData_WhenValuesMissing() {
        PolicyCheckAction.Response res = checkOne(null, null);
        Assert.areEqual('NO DATA', res.debtToIncomeResult, 'Missing DTI is NO DATA');
        Assert.areEqual('NO DATA', res.creditScoreResult, 'Missing score is NO DATA');
        Assert.areEqual(2, res.rulesFailed, 'Unchecked rules count as not passed');
        Assert.isTrue(res.summary.contains('not recorded'), 'Summary should say values are not recorded');
    }

    @IsTest
    static void summaryShouldNeverContainDecisionWords() {
        String summary = checkOne(655, 47.9).summary.toLowerCase();
        for (String word : new List<String>{ 'approve', 'decline', 'reject', 'recommend' }) {
            Assert.isFalse(summary.contains(word), 'Summary must not contain: ' + word);
        }
        Assert.isTrue(summary.contains('underwriter'), 'Summary should defer to the underwriter');
    }

    @IsTest
    static void shouldReturnNotFoundAndMissingInput_WhenBadNames() {
        PolicyCheckAction.Request missing = new PolicyCheckAction.Request();
        missing.applicationName = 'LA-NOT-A-RECORD';
        PolicyCheckAction.Request blank = new PolicyCheckAction.Request();
        blank.applicationName = '';
        Test.startTest();
        List<PolicyCheckAction.Response> responses = PolicyCheckAction.execute(new List<PolicyCheckAction.Request>{ missing, blank });
        Test.stopTest();
        Assert.areEqual('NOT_FOUND', responses[0].errorType, 'Unknown name is NOT_FOUND');
        Assert.areEqual('MISSING_INPUT', responses[1].errorType, 'Blank name is MISSING_INPUT');
    }

    @IsTest
    static void shouldReturnEmptyList_WhenNoRequests() {
        Assert.areEqual(0, PolicyCheckAction.execute(null).size(), 'Null input gives empty output');
    }

    @IsTest
    static void shouldCheckEveryRequest_WhenBulk() {
        List<String> names = TestDataFactory.namesOf(TestDataFactory.createLoanApplications(251, 700, 30, true));
        List<PolicyCheckAction.Request> requests = new List<PolicyCheckAction.Request>();
        for (String name : names) {
            PolicyCheckAction.Request req = new PolicyCheckAction.Request();
            req.applicationName = name;
            requests.add(req);
        }
        Test.startTest();
        List<PolicyCheckAction.Response> responses = PolicyCheckAction.execute(requests);
        Test.stopTest();
        Assert.areEqual(251, responses.size(), 'One response per request');
        for (PolicyCheckAction.Response res : responses) {
            Assert.areEqual(0, res.rulesFailed, 'All bulk records pass both rules');
        }
    }
}
