
namespace EaSa.HRMS.Common.Model.V1.Request.Master;

public class InsertDepartmentParameters
{
    public int CompanyId { get; set; }
    public int ParentDepartmentId { get; set; }
    public string DepartmentCode { get; set; } = string.Empty;
    public string DepartmentName { get; set; } = string.Empty;
}
