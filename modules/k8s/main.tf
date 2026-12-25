data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "k8s_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "k8s-vpc" }
}

resource "aws_subnet" "k8s_subnet" {
  count = 2

  vpc_id            = aws_vpc.k8s_vpc.id
  cidr_block        = "10.0.${count.index + 1}.0/24"
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "k8s-subnet-${count.index + 1}"
  }
}

resource "aws_internet_gateway" "k8s_igw" {
  vpc_id = aws_vpc.k8s_vpc.id
  tags   = { Name = "k8s-igw" }
}

resource "aws_route_table" "k8s_rt" {
  vpc_id = aws_vpc.k8s_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.k8s_igw.id
  }

  tags = { Name = "k8s-rt" }
}

resource "aws_route_table_association" "k8s_rta" {
 count = 2
  subnet_id      = aws_subnet.k8s_subnet[count.index].id
  route_table_id = aws_route_table.k8s_rt.id
}

resource "aws_security_group" "k8s_sg" {
  name   = "k8s-sg"
  vpc_id = aws_vpc.k8s_vpc.id

  # SSH
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Kubernetes API Server
  ingress {
    description = "Kubernetes API"
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # NodePort Services
  ingress {
    description = "NodePort Services"
    from_port   = 30000
    to_port     = 32767
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Kubelet API
  ingress {
    description = "Kubelet"
    from_port   = 10250
    to_port     = 10250
    protocol    = "tcp"
    self        = true
  }

  # Calico BGP
  ingress {
    description = "Calico BGP"
    from_port   = 179
    to_port     = 179
    protocol    = "tcp"
    self        = true
  }

  # Calico VXLAN
  ingress {
    description = "Calico VXLAN"
    from_port   = 4789
    to_port     = 4789
    protocol    = "udp"
    self        = true
  }

  # Allow all internal node communication
  ingress {
    description = "Node to Node Communication"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  # Outbound
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "k8s-sg"
  }
}
resource "aws_iam_role" "k8s_master_role" {
  name = "k8s-master-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}
resource "aws_iam_role_policy_attachment" "master_ecr_readonly" {
  role       = aws_iam_role.k8s_master_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_instance_profile" "master_profile" {
  name = "k8s-master-profile"
  role = aws_iam_role.k8s_master_role.name
}

# =====================
# MASTER NODE
# =====================
# Master node
resource "aws_instance" "master" {
  count         = var.master_count
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.medium"
  key_name      = var.key_name
  subnet_id     = aws_subnet.k8s_subnet[0].id
  iam_instance_profile = aws_iam_instance_profile.master_profile.name
  vpc_security_group_ids      = [aws_security_group.k8s_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 100
    delete_on_termination = true
  }
  user_data_replace_on_change = true
  user_data = join("\n", [
  file("${path.module}/../../scripts/master.sh"),

  # Create scripts directory
  "mkdir -p /home/ubuntu/scripts",

  # Copy post-master.sh
  "echo '${base64encode(file("${path.module}/../../scripts/post-master.sh"))}' | base64 -d > /home/ubuntu/scripts/post-master.sh",

  # Set ownership and permissions
  "chown -R ubuntu:ubuntu /home/ubuntu/scripts",
  "chmod +x /home/ubuntu/scripts/post-master.sh"
])

  tags = {
    Name = "k8s-master-${count.index}"
  }
}

# Worker nodes
resource "aws_instance" "worker" {
  count         = var.worker_count
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.large"
  key_name      = var.key_name
  subnet_id     = aws_subnet.k8s_subnet[0].id

  vpc_security_group_ids      = [aws_security_group.k8s_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 100
    delete_on_termination = true
  }
  user_data_replace_on_change = true
  user_data = join("\n", [
  file("${path.module}/../../scripts/worker.sh"),

  # Create scripts directory
  "mkdir -p /home/ubuntu/scripts",

  # Copy post-worker.sh
  "echo '${base64encode(file("${path.module}/../../scripts/post-worker.sh"))}' | base64 -d > /home/ubuntu/scripts/post-worker.sh",

  # Set ownership and permissions
  "chown -R ubuntu:ubuntu /home/ubuntu/scripts",
  "chmod +x /home/ubuntu/scripts/post-worker.sh"
])

  tags = {
    Name = "k8s-worker-${count.index}"
  }
}
