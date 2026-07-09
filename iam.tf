# ---------------------------------------------------------
#  Cloud Technician users: Console access + Programmatic access
#  ---------------------------------------------------------

resource "aws_iam_user" "cloud_technician_1" {
  name = "Cloud-Technician-1"
  tags = { Role = "Cloud Technician" }
}

resource "aws_iam_user" "cloud_technician_2" {
  name = "Cloud-Technician-2"
  tags = { Role = "Cloud Technician" }
}
# Console access (login profile) for Cloud Tecnician users. Password reset is required on first login.
# Note: without a pgp_key the generated password is stored in Terraform state file in plaintext. 

resource "aws_iam_user_login_profile" "cloud_technician_1" {
  user                    = aws_iam_user.cloud_technician_1.name
  password_reset_required = true
}

resource "aws_iam_user_login_profile" "cloud_technician_2" {
  user                    = aws_iam_user.cloud_technician_2.name
  password_reset_required = true
}

# Programmatic access (Access Key / Secret Key pair). Secrets land in state.
resource "aws_iam_access_key" "cloud_technician_1" {
  user = aws_iam_user.cloud_technician_1.name
}

resource "aws_iam_access_key" "cloud_technician_2" {
  user = aws_iam_user.cloud_technician_2.name
}

# -----------------------------------------------------------------------------
# Editor and Manager users: Console access only (no programmatic)
# -----------------------------------------------------------------------------
resource "aws_iam_user" "editor_1" {
  name = "Editor-1"
  tags = { Role = "Editor" }
}

resource "aws_iam_user" "manager_1" {
  name = "Manager-1"
  tags = { Role = "Manager" }
}

resource "aws_iam_user_login_profile" "editor_1" {
  user                    = aws_iam_user.editor_1.name
  password_reset_required = true
}

resource "aws_iam_user_login_profile" "manager_1" {
  user                    = aws_iam_user.manager_1.name
  password_reset_required = true
}

# Create IAM Group
resource "aws_iam_group" "tech_team" {
  name = "Local-Area-Times-Tech-Team"
}

resource "aws_iam_group_membership" "tech_team_membership" {
  name = "Local-Area-Times-Tech-Team-Membership"
  users = [
    aws_iam_user.cloud_technician_1.name,
    aws_iam_user.cloud_technician_2.name,
  ]
  group = aws_iam_group.tech_team.name
}

# ------------------------------------------------------------------------------
# Create the cloud technician policy with full access to S3, EC2, SQS, and Lambda
# ------------------------------------------------------------------------------
resource "aws_iam_policy" "cloud_technician" {
  name        = "Cloud-Technician-Policy" # friendly: "Cloud Technician Policy"
  description = "Full access to Amazon S3, EC2, SQS, and AWS Lambda"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "FullAccessS3EC2SQSLambda"
        Effect   = "Allow"
        Action   = ["s3:*", "ec2:*", "sqs:*", "lambda:*"]
        Resource = "*"
      }
    ]
  })
}

# Attach the cloud technician policy to the tech team group
resource "aws_iam_group_policy_attachment" "tech_team_cloud_technician" {
  group      = aws_iam_group.tech_team.name
  policy_arn = aws_iam_policy.cloud_technician.arn
}


# -----------------------------------------------------------------------------
# Create the "Management Policy": READ-ONLY access to S3, EC2, SQS, Lambda
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "management" {
  name        = "Management-Policy"
  description = "Read-only access to Amazon S3, EC2, SQS, and AWS Lambda"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadOnlyS3EC2SQSLambda"
        Effect = "Allow"
        Action = [
          "s3:Get*",
          "s3:List*",
          "s3:Describe*",
          "ec2:Describe*",
          "ec2:Get*",
          "sqs:Get*",
          "sqs:List*",
          "lambda:Get*",
          "lambda:List*",
        ]
        Resource = "*"
      }
    ]
  })
}

# Attach the management policy to the editor and manager users
resource "aws_iam_user_policy_attachment" "editor_1_management" {
  user       = aws_iam_user.editor_1.name
  policy_arn = aws_iam_policy.management.arn
}

resource "aws_iam_user_policy_attachment" "manager_1_management" {
  user       = aws_iam_user.manager_1.name
  policy_arn = aws_iam_policy.management.arn
}

# -----------------------------------------------------------------------------
# "LocalAreaTimesNewsUpdaterFunctionPolicy": least-privilege policy
#  for the news-updater Lambda (consume SQS, read images, mount EFS)
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "lambda_execution" {
  name        = "LocalAreaTimesNewsUpdaterFunctionPolicy"
  description = "Least-privilege permissions for the LocalAreaTimesNewsUpdater Lambda"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ConsumeNewsQueue"
        Effect   = "Allow"
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
        Resource = "arn:aws:sqs:us-east-1:368783956026:LocalAreaTimesNewsQueue"
      },
      {
        Sid    = "ReadImageObjects"
        Effect = "Allow"
        Action = "s3:GetObject"
        Resource = "arn:aws:s3:::udacity-368783956026/*"
      },
      {
        Sid    = "MountAndWriteEFS"
        Effect = "Allow"
        Action = ["elasticfilesystem:ClientMount", "elasticfilesystem:ClientWrite"]
        Resource = "arn:aws:elasticfilesystem:us-east-1:368783956026:file-system/fs-02ac7634da22359a1"
      },
    ]
  })
}

# -----------------------------------------------------------------------------
# "LocalAreaTimesNewsUpdaterFunctionRole": Lambda execution role with
#  the custom policy above + the AWS-managed VPC access policy
# -----------------------------------------------------------------------------
resource "aws_iam_role" "lambda_execution" {
  name        = "LocalAreaTimesNewsUpdaterFunctionRole"
  description = "Execution role for the LocalAreaTimesNewsUpdater Lambda function"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }
        Action    = "sts:AssumeRole"
      }
    ]
  })
}

# Attach the custom LocalAreaTimesNewsUpdaterFunctionPolicy to the Lambda execution role
resource "aws_iam_role_policy_attachment" "lambda_execution_custom" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = aws_iam_policy.lambda_execution.arn
}

# AWS-managed policy: ENI management inside the VPC (for EFS connectivity) + CloudWatch Logs
resource "aws_iam_role_policy_attachment" "lambda_vpc_access" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

