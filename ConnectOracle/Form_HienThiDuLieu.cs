using System;
using System.Data;
using System.Windows.Forms;
using Oracle.ManagedDataAccess.Client;

namespace ConnectOracle
{
    public partial class Form_HienThiDuLieu : Form
    {
        public Form_HienThiDuLieu()
        {
            InitializeComponent();
        }

        private void Form_HienThiDuLieu_Load(object sender, EventArgs e)
        {
            LoadListTables();
        }

        // 1. Hàm lấy danh sách tất cả các bảng của User đang đăng nhập
        private void LoadListTables()
        {
            try
            {
                OracleConnection conn = Database.Get_Connect();
                // Lấy tên các bảng mà User sở hữu
                string sql = "SELECT table_name FROM user_tables ORDER BY table_name";

                OracleDataAdapter da = new OracleDataAdapter(sql, conn);
                DataTable dt = new DataTable();
                da.Fill(dt);

                cboTables.DisplayMember = "TABLE_NAME";
                cboTables.ValueMember = "TABLE_NAME";
                cboTables.DataSource = dt;

                // Đặt mặc định không chọn bảng nào lúc đầu
                cboTables.SelectedIndex = -1;
            }
            catch (Exception ex)
            {
                MessageBox.Show("Lỗi tải danh sách bảng: " + ex.Message);
            }
        }

        // 2. Sự kiện khi người dùng chọn một bảng trong ComboBox
        private void cboTables_SelectedIndexChanged(object sender, EventArgs e)
        {
            if (cboTables.SelectedIndex != -1)
            {
                string tableName = cboTables.GetItemText(cboTables.SelectedItem);

                if (!string.IsNullOrEmpty(tableName) && tableName != "System.Data.DataRowView")
                {
                    LoadDataFromTable(tableName);
                }
            }
        }

        private void LoadDataFromTable(string tableName)
        {
            try
            {
                OracleConnection conn = Database.Get_Connect();
                // Thêm khoảng trắng và kiểm tra chuỗi SQL
                string sql = "SELECT * FROM " + tableName;

                OracleDataAdapter da = new OracleDataAdapter(sql, conn);
                DataTable dt = new DataTable();
                da.Fill(dt);

                dgvData.DataSource = dt;
                dgvData.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
            }
            catch (Exception ex)
            {
                // Thông báo lỗi rõ ràng hơn để debug
                MessageBox.Show("Lỗi lấy dữ liệu bảng " + tableName + ": " + ex.Message);
            }
        }
    }
}