using EaSa.HRMS.Common.Model.V1.Entity;
using EaSa.HRMS.Common.Model.V1.Request.Employee;

namespace EaSa.HRMS.DataLayer.Interface;

public interface IEmployeeRepository
{
    Task<IReadOnlyList<EmployeeDetails>> GetAllAsync(int? companyId, string? search, int pageNumber, int pageSize, CancellationToken cancellationToken);
    Task<EmployeeDetails?> GetByIdAsync(int employeeId, CancellationToken cancellationToken);
    Task<int> CreateAsync(CreateEmployeeRequest request, CancellationToken cancellationToken);
    Task<bool> UpdateAsync(int employeeId, UpdateEmployeeRequest request, CancellationToken cancellationToken);
    Task<bool> DeleteAsync(int employeeId, CancellationToken cancellationToken);
}
