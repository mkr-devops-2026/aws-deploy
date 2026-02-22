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
  vpc_id            = aws_vpc.k8s_vpc.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = { Name = "k8s-subnet" }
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
  subnet_id      = aws_subnet.k8s_subnet.id
  route_table_id = aws_route_table.k8s_rt.id
}

resource "aws_security_group" "k8s_sg" {
  name   = "k8s-sg"
  vpc_id = aws_vpc.k8s_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 30000
    to_port     = 32767
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "k8s-sg" }
}

# =====================
# MASTER NODE
# =====================
resource "aws_instance" "master" {
  count         = var.master_count
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.small"
  key_name      = var.key_name
  subnet_id     = aws_subnet.k8s_subnet.id

  vpc_security_group_ids      = [aws_security_group.k8s_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp2"
    volume_size           = 25
    delete_on_termination = true
  }

  user_data = file("${path.module}/../../scripts/master.sh")

  tags = {
    Name = "k8s-master-${count.index}"
  }
}

# =====================
# FETCH JOIN COMMAND
# =====================
# On master: generate join command and save to SSM
resource "null_resource" "save_join_command" {
  depends_on = [aws_instance.master]

  provisioner "remote-exec" {
    inline = [
      "JOIN_CMD=$(sudo kubeadm token create --print-join-command)",
      "echo $JOIN_CMD > /home/ubuntu/join-command.sh",
      "aws ssm put-parameter --name '/k8s/join_command' --value \"$JOIN_CMD\" --type String --overwrite"
    ]

    connection {
      type        = "ssh"
      host        = aws_instance.master[0].public_ip
      user        = "ubuntu"
      private_key = var.private_key
    }
  }
}

# Now workers can read it
data "aws_ssm_parameter" "join_command" {
  depends_on = [null_resource.save_join_command]
  name       = "/k8s/join_command"
}

# Worker nodes
resource "aws_instance" "worker" {
  count         = var.worker_count
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.small"
  key_name      = var.key_name
  subnet_id     = aws_subnet.k8s_subnet.id

  vpc_security_group_ids      = [aws_security_group.k8s_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp2"
    volume_size           = 25
    delete_on_termination = true
  }

  depends_on = [null_resource.save_join_command]

  user_data = templatefile("${path.module}/../../scripts/worker.sh", {
    MASTER_IP    = aws_instance.master[0].private_ip
    JOIN_COMMAND = data.aws_ssm_parameter.join_command.value
  })

  tags = {
    Name = "k8s-worker-${count.index}"
  }
}