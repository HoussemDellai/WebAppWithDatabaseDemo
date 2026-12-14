using System.ComponentModel.DataAnnotations;
using System.Net;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using WebApp.Controllers;
using WebApp.Data;
using WebApp.Models;

namespace WebApp.UnitTest
{
    [TestClass]
    public class EmployeeModelValidationTests
    {
        [TestMethod]
        public void ValidEmployee_PassesValidation()
        {
            var employee = new Employee
            {
                Fullname = "Adam John",
                Department = "Marketing",
                Email = "adam.john@email.com",
                Phone = "2423282992",
                Address = "74 Avenue Tunis"
            };

            var results = ValidateModel(employee);
            Assert.AreEqual(0, results.Count);
        }

        [TestMethod]
        public void MissingRequiredFields_FailsValidation()
        {
            var employee = new Employee();

            var results = ValidateModel(employee);
            var memberNames = results.SelectMany(r => r.MemberNames).ToList();

            CollectionAssert.Contains(memberNames, nameof(Employee.Fullname));
            CollectionAssert.Contains(memberNames, nameof(Employee.Department));
            CollectionAssert.Contains(memberNames, nameof(Employee.Email));
        }

        [TestMethod]
        public void InvalidEmailAndOverlengthEmail_FailsValidation()
        {
            var invalidEmailEmployee = new Employee
            {
                Fullname = "Jane Doe",
                Department = "Engineering",
                Email = "not-an-email"
            };

            var results = ValidateModel(invalidEmailEmployee);
            CollectionAssert.Contains(results.SelectMany(r => r.MemberNames).ToList(), nameof(Employee.Email));

            var overlengthEmailEmployee = new Employee
            {
                Fullname = "Jane Doe",
                Department = "Engineering",
                Email = new string('a', 45) + "@example.com"
            };

            var lengthResults = ValidateModel(overlengthEmailEmployee);
            CollectionAssert.Contains(lengthResults.SelectMany(r => r.MemberNames).ToList(), nameof(Employee.Email));
        }

        private static List<ValidationResult> ValidateModel(object model)
        {
            var validationResults = new List<ValidationResult>();
            var context = new ValidationContext(model);
            Validator.TryValidateObject(model, context, validationResults, validateAllProperties: true);
            return validationResults;
        }
    }

    [TestClass]
    public class EmployeesControllerTests
    {
        private SqliteConnection _connection = default!;
        private WebAppContext _context = default!;
        private EmployeesController _controller = default!;

        [TestInitialize]
        public async Task InitializeAsync()
        {
            _connection = new SqliteConnection("Data Source=:memory:");
            await _connection.OpenAsync();

            var options = new DbContextOptionsBuilder<WebAppContext>()
                .UseSqlite(_connection)
                .Options;

            _context = new WebAppContext(options);
            await _context.Database.EnsureCreatedAsync();
            _controller = new EmployeesController(_context);
        }

        [TestCleanup]
        public async Task CleanupAsync()
        {
            await _context.DisposeAsync();
            await _connection.DisposeAsync();
        }

        [TestMethod]
        public async Task CreateAndReadEmployee_PersistsAndReturnsEmployee()
        {
            var employee = new Employee
            {
                Fullname = "Myriam Doe",
                Department = "Sales",
                Email = "myriam.doe@email.com",
                Phone = "2487678679",
                Address = "89 Avenue Beja"
            };

            var createResult = await _controller.Create(employee);
            var redirect = createResult as RedirectToActionResult;
            Assert.IsNotNull(redirect);
            Assert.AreEqual(nameof(EmployeesController.Index), redirect.ActionName);

            var indexResult = await _controller.Index() as ViewResult;
            Assert.IsNotNull(indexResult);
            var model = (indexResult.Model as IEnumerable<Employee>)?.ToList();
            Assert.IsNotNull(model);
            Assert.AreEqual(1, model.Count);
            Assert.AreEqual("Myriam Doe", model[0].Fullname);

            var detailsResult = await _controller.Details(model[0].Id) as ViewResult;
            Assert.IsNotNull(detailsResult);
            Assert.AreEqual("myriam.doe@email.com", ((Employee)detailsResult.Model!).Email);
        }

        [TestMethod]
        public async Task EditEmployee_MismatchedIdReturnsNotFound_ValidEditUpdatesRecord()
        {
            var employee = new Employee
            {
                Fullname = "Sam Yasser",
                Department = "Engineering",
                Email = "sam.yasser@email.com"
            };
            _context.Employee.Add(employee);
            await _context.SaveChangesAsync();

            var mismatchResult = await _controller.Edit(employee.Id + 99, employee);
            Assert.IsInstanceOfType<NotFoundResult>(mismatchResult);

            employee.Department = "Platform Engineering";
            var updateResult = await _controller.Edit(employee.Id, employee);
            Assert.IsInstanceOfType<RedirectToActionResult>(updateResult);

            var updated = await _context.Employee.FindAsync(employee.Id);
            Assert.IsNotNull(updated);
            Assert.AreEqual("Platform Engineering", updated.Department);
        }

        [TestMethod]
        public async Task DeleteConfirmed_MissingIdDoesNotThrow_ExistingIdRemovesRecord()
        {
            var missingDeleteResult = await _controller.DeleteConfirmed(9999);
            Assert.IsInstanceOfType<RedirectToActionResult>(missingDeleteResult);

            var employee = new Employee
            {
                Fullname = "Temp User",
                Department = "HR",
                Email = "temp.user@email.com"
            };
            _context.Employee.Add(employee);
            await _context.SaveChangesAsync();

            var existingDeleteResult = await _controller.DeleteConfirmed(employee.Id);
            Assert.IsInstanceOfType<RedirectToActionResult>(existingDeleteResult);
            Assert.AreEqual(0, await _context.Employee.CountAsync());
        }
    }

    [TestClass]
    public class WebAppIntegrationTests
    {
        private string _sqliteDbPath = default!;
        private WebApplicationFactory<Program> _factory = default!;

        [TestInitialize]
        public void Initialize()
        {
            _sqliteDbPath = Path.Combine(Path.GetTempPath(), $"webapp-integration-{Guid.NewGuid():N}.db");

            _factory = new WebApplicationFactory<Program>()
                .WithWebHostBuilder(builder =>
                {
                    builder.UseEnvironment("Development");
                    builder.ConfigureAppConfiguration((_, config) =>
                    {
                        config.AddInMemoryCollection(new Dictionary<string, string?>
                        {
                            ["DatabaseProvider"] = "Sqlite",
                            ["ConnectionStrings:WebAppContext"] = $"Data Source={_sqliteDbPath};Pooling=False",
                            ["Database:EnsureCreatedOnStartup"] = "true"
                        });
                    });
                });
        }

        [TestCleanup]
        public void Cleanup()
        {
            _factory.Dispose();
            if (File.Exists(_sqliteDbPath))
            {
                File.Delete(_sqliteDbPath);
            }
        }

        [TestMethod]
        public async Task Endpoints_HomeEmployeesAndHealth_ReturnSuccess()
        {
            using var client = _factory.CreateClient();

            var homeResponse = await client.GetAsync("/");
            Assert.AreEqual(HttpStatusCode.OK, homeResponse.StatusCode);

            var employeesResponse = await client.GetAsync("/Employees");
            Assert.AreEqual(HttpStatusCode.OK, employeesResponse.StatusCode);
            var employeesHtml = await employeesResponse.Content.ReadAsStringAsync();
            StringAssert.Contains(employeesHtml, "Create New");

            var healthResponse = await client.GetAsync("/health");
            Assert.AreEqual(HttpStatusCode.OK, healthResponse.StatusCode);
            Assert.AreEqual("Healthy", await healthResponse.Content.ReadAsStringAsync());
        }
    }
}
