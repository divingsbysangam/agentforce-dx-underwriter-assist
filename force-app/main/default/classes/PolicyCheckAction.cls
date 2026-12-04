/**
 * Agentforce action: checks a loan application against the bank's fixed policy rules.
 * The thresholds live in code, not in the model's instructions, so the result is the same every time.
 * Reports pass or fail per rule. It never approves, declines or recommends a decision.
 */
public with sharing class PolicyCheckAction {

    /** Highest debt to income ratio allowed, as a percent. */
    public static final Decimal MAX_DEBT_TO_INCOME = 43;
    /** Lowest credit score allowed. */
    public static final Decimal MIN_CREDIT_SCORE = 680;

    private static final String PASS = 'PASS';
    private static final String FAIL = 'FAIL';
    private static final String NO_DATA = 'NO DATA';

    /**
     * Runs the policy rules for each requested loan application.
     * @param requests One request per application name
     * @return One response per request, in the same order
     */
    @InvocableMethod(
        label='Run Loan Policy Check'
        description='Checks a loan application name such as LA-0004 against fixed rules: debt to income at most 43 percent and credit score at least 680. Returns pass or fail per rule. Does not approve or decline.'
        category='Underwriter Assist'
    )
    public static List<Response> execute(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null || requests.isEmpty()) {
            return responses;
        }
        List<String> rawNames = new List<String>();
        for (Request req : requests) {
            rawNames.add(req?.applicationName);
        }
        Map<String, Loan_Application__c> applicationsByName;
        try {
            applicationsByName = LoanApplicationSelector.getByNames(LoanApplicationSelector.normalize(rawNames));
        } catch (Exception e) {
            for (Request req : requests) {
                responses.add(failure('Could not read loan applications: ' + e.getMessage(), e.getTypeName()));
            }
            return responses;
        }
        for (Request req : requests) {
            responses.add(buildResponse(req?.applicationName, applicationsByName));
        }
        return responses;
    }

    private static Response buildResponse(String rawName, Map<String, Loan_Application__c> applicationsByName) {
        if (String.isBlank(rawName)) {
            return failure('No loan application name was given.', 'MISSING_INPUT');
        }
        Loan_Application__c application = applicationsByName.get(rawName.trim().toUpperCase());
        if (application == null) {
            return failure('No loan application named ' + rawName.trim() + ' was found.', 'NOT_FOUND');
        }
        Response res = new Response();
        res.isSuccess = true;
        res.applicationName = application.Name;
        res.debtToIncome = application.Debt_To_Income__c;
        res.creditScore = application.Credit_Score__c;
        res.maxDebtToIncome = MAX_DEBT_TO_INCOME;
        res.minCreditScore = MIN_CREDIT_SCORE;
        res.debtToIncomeResult = application.Debt_To_Income__c == null
            ? NO_DATA
            : (application.Debt_To_Income__c <= MAX_DEBT_TO_INCOME ? PASS : FAIL);
        res.creditScoreResult = application.Credit_Score__c == null
            ? NO_DATA
            : (application.Credit_Score__c >= MIN_CREDIT_SCORE ? PASS : FAIL);
        res.rulesFailed = (res.debtToIncomeResult == PASS ? 0 : 1) + (res.creditScoreResult == PASS ? 0 : 1);
        res.summary = application.Name + ': debt to income ' + describe(application.Debt_To_Income__c) + '% (limit '
            + MAX_DEBT_TO_INCOME + '%) ' + res.debtToIncomeResult + '; credit score ' + describe(application.Credit_Score__c)
            + ' (minimum ' + MIN_CREDIT_SCORE + ') ' + res.creditScoreResult
            + '. Policy results are information for the underwriter, who makes the decision.';
        return res;
    }

    private static String describe(Decimal value) {
        return value == null ? 'not recorded' : String.valueOf(value);
    }

    private static Response failure(String message, String type) {
        Response res = new Response();
        res.isSuccess = false;
        res.errorMessage = message;
        res.errorType = type;
        return res;
    }

    /** Input for one policy check. */
    public class Request {
        @InvocableVariable(label='Application Name' description='Loan application name, for example LA-0004' required=true)
        public String applicationName;
    }

    /** Per-rule results for one loan application. */
    public class Response {
        @InvocableVariable(label='Success' description='True when the application was found and checked')
        public Boolean isSuccess;
        @InvocableVariable(label='Error Message' description='Why the check failed to run')
        public String errorMessage;
        @InvocableVariable(label='Error Type' description='Failure category')
        public String errorType;
        @InvocableVariable(label='Application Name' description='Loan application name')
        public String applicationName;
        @InvocableVariable(label='Debt To Income' description='Actual debt to income percent')
        public Decimal debtToIncome;
        @InvocableVariable(label='Max Debt To Income' description='Policy limit for debt to income percent')
        public Decimal maxDebtToIncome;
        @InvocableVariable(label='Debt To Income Result' description='PASS, FAIL or NO DATA')
        public String debtToIncomeResult;
        @InvocableVariable(label='Credit Score' description='Actual credit score')
        public Decimal creditScore;
        @InvocableVariable(label='Min Credit Score' description='Policy minimum credit score')
        public Decimal minCreditScore;
        @InvocableVariable(label='Credit Score Result' description='PASS, FAIL or NO DATA')
        public String creditScoreResult;
        @InvocableVariable(label='Rules Failed' description='Number of rules that did not pass')
        public Integer rulesFailed;
        @InvocableVariable(label='Summary' description='One-line result per rule, with no approve or decline wording')
        public String summary;
    }
}
