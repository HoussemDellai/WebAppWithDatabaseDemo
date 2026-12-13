CREATE TABLE [dbo].[Employee] (
    [Id]         INT            IDENTITY (1, 1) NOT NULL,
    [Fullname]   NVARCHAR (100) NOT NULL,
    [Department] NVARCHAR (100) NOT NULL,
    [Email]      NVARCHAR (50)  NOT NULL,
    [Phone]      NVARCHAR (50)  NULL,
    [Address]    NVARCHAR (200) NULL,
    CONSTRAINT [PK_Employee] PRIMARY KEY CLUSTERED ([Id] ASC)
);
