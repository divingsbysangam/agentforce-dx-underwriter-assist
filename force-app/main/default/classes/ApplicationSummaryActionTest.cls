/**
 * Tests for ApplicationSummaryAction and LoanApplicationSelector.
 */
@IsTest
private class ApplicationSummaryActionTest {

    private static final Decimal CREDIT_SCORE = 655;
    private static final Decimal DEBT_TO_INCOME = 47.9;
    private static final Integer BULK_COUNT = 251;

    @TestSetup
    static void setupTestData() {
        TestDataFactory.createLoanApplications(1, CREDIT_SCORE, DEBT_TO_INCOME, true);
    }

    private static String existingName() {
        return [SELECT Name FROM Loan_Application__c LIMIT 1].Name;
    }

    private static List<ApplicationSummaryAction.Response> run(List<String> names) {
        List<ApplicationSummaryAction.Request> requests = new List<ApplicationSummaryAction.Request>();
        for (String name : names) {
            ApplicationSummaryAction.Request req = new ApplicationSummaryAction.Request();
            req.applicationName = name;
            requests.add(req);
        }
        Test.startTest();
        List<ApplicationSummaryAction.Response> responses = ApplicationSummaryAction.execute(requests);
        Test.stopTest();
        return responses;
    }

    @IsTest
    static void shouldReturnAllFields_WhenApplicationExists() {
        String name = existingName();
        ApplicationSummaryAction.Response res = run(new List<String>{ name })[0];
        Assert.isTrue(res.isSuccess, 'Lookup should succeed');
        Assert.areEqual(name, res.applicationName, 'Name should match');
        Assert.areEqual('Line of Credit', res.loanType, 'Loan type should match');
        Assert.areEqual(300000, res.loanAmount, 'Amount should match');
        Assert.areEqual(CREDIT_SCORE, res.creditScore, 'Credit score should match');
        Assert.areEqual(DEBT_TO_INCOME, res.debtToIncome, 'Debt to income should match');
        Assert.areEqual('Bank statements, AR aging report', res.missingDocuments, 'Missing documents should match');
        Assert.areEqual('High', res.riskRating, 'Risk rating should match');
        Assert.areEqual('Documents Pending', res.status, 'Status should match');
    }

    @IsTest
    static void shouldMatch_WhenNameHasDifferentCaseAndSpaces() {
        String name = existingName();
        ApplicationSummaryAction.Response res = run(new List<String>{ '  ' + name.toLowerCase() + ' ' })[0];
        Assert.isTrue(res.isSuccess, 'Lookup should ignore case and surrounding spaces');
        Assert.areEqual(name, res.applicationName, 'Stored name should be returned');
    }

    @IsTest
    static void shouldReturnNotFound_WhenApplicationMissing() {
        ApplicationSummaryAction.Response res = run(new List<String>{ 'LA-NOT-A-RECORD' })[0];
        Assert.isFalse(res.isSuccess, 'Lookup should fail');
        Assert.areEqual('NOT_FOUND', res.errorType, 'Error type should be NOT_FOUND');
    }

    @IsTest
    static void shouldReturnMissingInput_WhenNameBlank() {
        ApplicationSummaryAction.Response res = run(new List<String>{ '   ' })[0];
        Assert.isFalse(res.isSuccess, 'Blank name should fail');
        Assert.areEqual('MISSING_INPUT', res.errorType, 'Error type should be MISSING_INPUT');
    }

    @IsTest
    static void shouldReturnMissingInput_WhenNameNull() {
        ApplicationSummaryAction.Response res = run(new List<String>{ null })[0];
        Assert.areEqual('MISSING_INPUT', res.errorType, 'Null name should be MISSING_INPUT');
    }

    @IsTest
    static void shouldReturnNone_WhenNoDocumentsMissing() {
        Loan_Application__c application = [SELECT Id FROM Loan_Application__c LIMIT 1];
        application.Missing_Documents__c = null;
        update application;
        ApplicationSummaryAction.Response res = run(new List<String>{ existingName() })[0];
        Assert.areEqual('None', res.missingDocuments, 'Blank missing documents should read None');
    }

    @IsTest
    static void shouldReturnEachApplicationsOwnDocuments_WhenDocumentsDiffer() {
        List<Loan_Application__c> applications = TestDataFactory.createLoanApplications(3, CREDIT_SCORE, DEBT_TO_INCOME, false);
        applications[0].Missing_Documents__c = 'Pay stubs';
        applications[1].Missing_Documents__c = null;
        applications[2].Missing_Documents__c = 'Personal guarantee, Farm lease agreement';
        insert applications;
        List<String> names = TestDataFactory.namesOf(applications);
        // Ask in a different order than the records were created to prove results follow the request, not insert order.
        List<ApplicationSummaryAction.Response> responses = run(new List<String>{ names[2], names[0], names[1] });
        Assert.areEqual('Personal guarantee, Farm lease agreement', responses[0].missingDocuments, 'Third record keeps its own documents');
        Assert.areEqual('Pay stubs', responses[1].missingDocuments, 'First record keeps its own documents');
        Assert.areEqual('None', responses[2].missingDocuments, 'Second record has none missing');
    }

    @IsTest
    static void shouldReturnNone_WhenMissingDocumentsIsOnlyWhitespace() {
        Loan_Application__c application = [SELECT Id FROM Loan_Application__c LIMIT 1];
        application.Missing_Documents__c = '   ';
        update application;
        ApplicationSummaryAction.Response res = run(new List<String>{ existingName() })[0];
        Assert.areEqual('None', res.missingDocuments, 'Whitespace-only missing documents should read None');
    }

    @IsTest
    static void shouldReturnEmptyList_WhenNoRequests() {
        Assert.areEqual(0, ApplicationSummaryAction.execute(new List<ApplicationSummaryAction.Request>()).size(), 'Empty input gives empty output');
        Assert.areEqual(0, ApplicationSummaryAction.execute(null).size(), 'Null input gives empty output');
    }

    @IsTest
    static void shouldAnswerEveryRequestInOrder_WhenBulk() {
        List<String> names = TestDataFactory.namesOf(TestDataFactory.createLoanApplications(BULK_COUNT, CREDIT_SCORE, DEBT_TO_INCOME, true));
        List<ApplicationSummaryAction.Response> responses = run(names);
        Assert.areEqual(BULK_COUNT, responses.size(), 'One response per request');
        for (Integer i = 0; i < BULK_COUNT; i++) {
            Assert.areEqual(names[i], responses[i].applicationName, 'Responses should keep request order');
        }
    }

    @IsTest
    static void selectorShouldReturnEmptyMap_WhenNoNames() {
        Assert.isTrue(LoanApplicationSelector.getByNames(new Set<String>()).isEmpty(), 'Empty set gives empty map');
        Assert.isTrue(LoanApplicationSelector.getByNames(null).isEmpty(), 'Null gives empty map');
        Assert.isTrue(LoanApplicationSelector.normalize(null).isEmpty(), 'Null list normalizes to empty set');
    }
}
