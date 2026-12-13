using Microsoft.VisualStudio.TestTools.UnitTesting;
using OpenQA.Selenium;
using OpenQA.Selenium.Chrome;
using OpenQA.Selenium.Support.UI;

namespace SeleniumUiTests
{
    [TestClass]
    public class EmployeesUiTests
    {
        private string _websiteUrl = "https://localhost:7048/";
        private ChromeDriver? _browserDriver;

        public TestContext TestContext { get; set; } = default!;

        [TestInitialize]
        public void Initialize()
        {
            var configuredUrl = TestContext.Properties["webAppUrl"]?.ToString()
                ?? Environment.GetEnvironmentVariable("WEBAPP_URL")
                ?? _websiteUrl;

            _websiteUrl = configuredUrl.EndsWith('/') ? configuredUrl : configuredUrl + "/";

            var options = new ChromeOptions
            {
                AcceptInsecureCertificates = true
            };
            options.AddArgument("--headless=new");
            options.AddArgument("--no-sandbox");
            options.AddArgument("--disable-dev-shm-usage");
            options.AddArgument("--window-size=1920,1080");

            _browserDriver = new ChromeDriver(options);
        }

        [TestMethod]
        [TestCategory("Selenium")]
        [DataRow("Adam John", "Marketing", "adam.john@email.com", "2423282992", "74 Avenue Tunis")]
        [DataRow("Myriam Doe", "Sales", "myriam.doe@email.com", "2487678679", "89 Avenue Beja")]
        [DataRow("Sam Yasser", "Engineering", "sam.yasser@email.com", "9627656254", "9 Rue Tabarka")]
        public void CreateEmployee(string fullname, string department, string email, string phone, string address)
        {
            Assert.IsNotNull(_browserDriver);

            _browserDriver.Navigate().GoToUrl(_websiteUrl + "Employees/Create");
            var wait = new WebDriverWait(_browserDriver, TimeSpan.FromSeconds(20));

            var fullnameInput = wait.Until(driver => driver.FindElement(By.Id("Fullname")));
            fullnameInput.Clear();
            fullnameInput.SendKeys(fullname);

            var departmentInput = _browserDriver.FindElement(By.Id("Department"));
            departmentInput.Clear();
            departmentInput.SendKeys(department);

            var emailInput = _browserDriver.FindElement(By.Id("Email"));
            emailInput.Clear();
            emailInput.SendKeys(email);

            var phoneInput = _browserDriver.FindElement(By.Id("Phone"));
            phoneInput.Clear();
            phoneInput.SendKeys(phone);

            var addressInput = _browserDriver.FindElement(By.Id("Address"));
            addressInput.Clear();
            addressInput.SendKeys(address);

            var resultsDir = TestContext.TestRunResultsDirectory ?? Path.GetTempPath();
            Directory.CreateDirectory(resultsDir);
            var safeName = string.Join("_", fullname.Split(Path.GetInvalidFileNameChars(), StringSplitOptions.RemoveEmptyEntries));
            var screenshotPath = Path.Combine(resultsDir, $"{safeName}-{Guid.NewGuid():N}.png");

            var screenshot = _browserDriver.GetScreenshot();
            screenshot.SaveAsFile(screenshotPath);
            TestContext.AddResultFile(screenshotPath);

            _browserDriver.FindElement(By.Id("SubmitButton")).Click();

            var tableText = wait.Until(driver =>
            {
                var table = driver.FindElements(By.CssSelector("table.table")).FirstOrDefault();
                return table != null && table.Text.Contains(fullname, StringComparison.Ordinal) ? table.Text : null;
            });

            Assert.IsNotNull(tableText);
            StringAssert.Contains(tableText, fullname);
            StringAssert.Contains(tableText, department);
            StringAssert.Contains(tableText, email);
            StringAssert.Contains(tableText, phone);
            StringAssert.Contains(tableText, address);
        }

        [TestCleanup]
        public void Cleanup()
        {
            _browserDriver?.Quit();
            _browserDriver?.Dispose();
            _browserDriver = null;
        }
    }
}
